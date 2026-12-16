#!/usr/bin/env bash
# Serve a model with vLLM under the name "policy" on port 8000.
#   bash scripts/serve.sh [MODEL]          (MODEL = HF id or local path)
# vLLM runs from its own environment in /workspace/.vllm/VERSION (installed once by
# runpod_setup.sh, or here on first use), so its torch/CUDA pins never conflict with
# the training environment.
set -euo pipefail
MODEL="${1:-Qwen/Qwen2.5-1.5B-Instruct}"
[ -f /etc/profile.d/termrl.sh ] && source /etc/profile.d/termrl.sh
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"

VLLM="$(cd "$REPO_DIR" && uv run python -m termrl.vllm_server install --version "${VLLM_VERSION:-0.19.1}")"
exec "$VLLM" serve "$MODEL" \
  --served-model-name policy \
  --port "${PORT:-8000}" \
  --max-model-len "${MAX_MODEL_LEN:-16384}" \
  --gpu-memory-utilization "${GPU_MEM:-0.85}" \
  --tensor-parallel-size "${TP:-1}" \
  "${@:2}"
