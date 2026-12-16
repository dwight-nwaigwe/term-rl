"""Install vLLM once, and start/stop a vLLM OpenAI-compatible server as a subprocess (used by iterate.py).

vLLM lives in its own environment, VLLM_HOME/VERSION (default /workspace/.vllm/0.19.1), separate from
the training environment so its torch/CUDA pins never conflict with it. It is installed once (by
scripts/runpod_setup.sh, or on first use) and then started directly, so starting vLLM never installs
anything and does not depend on uv's cache.

    python -m termrl.vllm_server install [--version 0.19.1]   # install if missing; prints the vllm path
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import signal
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

DEFAULT_VERSION = "0.19.1"
INSTALL_NEEDS_BYTES = 15e9  # room for the downloaded wheels plus the installed environment (about 10 GB)


def vllm_home() -> Path:
    return Path(os.environ.get("VLLM_HOME") or Path(os.environ.get("WORKSPACE", "/workspace")) / ".vllm")


def ensure_vllm(version: str = DEFAULT_VERSION) -> Path:
    """Return the path of the `vllm` executable for `version`, installing it first if needed."""
    env = vllm_home() / version
    exe, marker = env / "bin" / "vllm", env / ".installed"
    if marker.exists() and exe.exists():
        return exe
    env.parent.mkdir(parents=True, exist_ok=True)
    shutil.rmtree(env, ignore_errors=True)  # remove a half-finished install
    free = shutil.disk_usage(env.parent).free
    if free < INSTALL_NEEDS_BYTES:
        raise RuntimeError(
            f"Installing vLLM {version} needs about {INSTALL_NEEDS_BYTES / 1e9:.0f} GB free on {env.parent}, "
            f"but only {free / 1e9:.1f} GB is free. Free some space (see Troubleshooting in README.md) and retry.")
    print(f"Installing vLLM {version} into {env} (one time, about 10 GB)...", file=sys.stderr, flush=True)
    try:
        subprocess.run(["uv", "venv", "-q", "--python", "3.12", str(env)], check=True)
        # --no-cache: the downloaded wheels go to a temporary cache that is deleted afterwards, and the
        # environment gets its own copy of every file, so cleaning uv's cache never affects it.
        subprocess.run(["uv", "pip", "install", "-q", "--no-cache", "--link-mode", "copy",
                        "--python", str(env / "bin" / "python"), f"vllm=={version}"], check=True)
        # Check the installed version without importing vllm (importing it needs a GPU).
        check = "import importlib.metadata as m, sys; sys.exit(m.version('vllm') != sys.argv[1])"
        subprocess.run([str(env / "bin" / "python"), "-c", check, version], check=True)
        if not exe.exists():
            raise RuntimeError(f"{exe} is missing after installing vLLM {version}")
    except (subprocess.CalledProcessError, OSError):
        shutil.rmtree(env, ignore_errors=True)
        raise
    marker.write_text(version + "\n")
    print(f"vLLM {version} installed: {exe}", file=sys.stderr, flush=True)
    return exe


class VLLMServer:
    def __init__(
        self,
        model: str,
        port: int = 8000,
        served_name: str = "policy",
        version: str = DEFAULT_VERSION,
        gpu_memory_utilization: float = 0.85,
        max_model_len: int = 16384,
        tensor_parallel_size: int = 1,
        extra_args: list[str] | None = None,
        log_path: str | Path = "vllm.log",
        startup_timeout: float = 1800,
        lora_path: str | Path | None = None,
        max_lora_rank: int = 64,
        plain_sampling: bool = False,
    ):
        """lora_path: serve base model + this LoRA adapter; requests to `served_name` use the adapter.
        plain_sampling: ignore the model's generation_config.json (top_p/top_k/repetition penalty), so
        samples come from the plain softmax at the requested temperature, as RL needs."""
        self.model, self.port, self.served_name, self.version = model, port, served_name, version
        self.args = [
            "serve", model,
            "--port", str(port),
            "--served-model-name", "base" if lora_path else served_name,
            "--gpu-memory-utilization", str(gpu_memory_utilization),
            "--max-model-len", str(max_model_len),
            "--tensor-parallel-size", str(tensor_parallel_size),
        ]
        if lora_path:
            self.args += ["--enable-lora", "--max-lora-rank", str(max_lora_rank), "--lora-modules", f"{served_name}={lora_path}"]
        if plain_sampling:
            self.args += ["--generation-config", "vllm"]
        self.args += list(extra_args or [])
        self.cmd: list[str] = []
        self.log_path = Path(log_path)
        self.startup_timeout = startup_timeout
        self.proc: subprocess.Popen | None = None

    @property
    def base_url(self) -> str:
        return f"http://localhost:{self.port}/v1"

    def _ready(self) -> bool:
        try:
            with urllib.request.urlopen(f"{self.base_url}/models", timeout=5) as r:
                return any(m["id"] == self.served_name for m in json.loads(r.read())["data"])
        except Exception:  # noqa: BLE001
            return False

    def start(self) -> "VLLMServer":
        if self._ready():
            raise RuntimeError(f"Something is already serving on port {self.port}; stop it first.")
        self.cmd = [str(ensure_vllm(self.version)), *self.args]
        self.log_path.parent.mkdir(parents=True, exist_ok=True)
        log = self.log_path.open("w")
        print(f"Starting vLLM: {' '.join(self.cmd)}\n  log: {self.log_path}", flush=True)
        self.proc = subprocess.Popen(self.cmd, stdout=log, stderr=subprocess.STDOUT, start_new_session=True, env=os.environ.copy())
        t0 = time.time()
        while time.time() - t0 < self.startup_timeout:
            if self.proc.poll() is not None:
                raise RuntimeError(f"vLLM exited with code {self.proc.returncode}; see {self.log_path}")
            if self._ready():
                print(f"vLLM ready after {time.time() - t0:.0f}s", flush=True)
                return self
            time.sleep(5)
        self.stop()
        raise TimeoutError(f"vLLM not ready after {self.startup_timeout}s; see {self.log_path}")

    def stop(self) -> None:
        if self.proc is None or self.proc.poll() is not None:
            return
        os.killpg(self.proc.pid, signal.SIGTERM)
        try:
            self.proc.wait(timeout=90)
        except subprocess.TimeoutExpired:
            os.killpg(self.proc.pid, signal.SIGKILL)
            self.proc.wait()
        time.sleep(5)  # give the driver a moment to release GPU memory
        print("vLLM stopped", flush=True)

    def __enter__(self) -> "VLLMServer":
        return self.start()

    def __exit__(self, *exc) -> None:
        self.stop()


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    ins = sub.add_parser("install", help="install vLLM if it is not installed yet, then print the path of its executable")
    ins.add_argument("--version", default=os.environ.get("VLLM_VERSION") or DEFAULT_VERSION)
    args = ap.parse_args()
    try:
        print(ensure_vllm(args.version))
    except (RuntimeError, subprocess.CalledProcessError) as e:
        sys.exit(f"error: {e}")


if __name__ == "__main__":
    main()
