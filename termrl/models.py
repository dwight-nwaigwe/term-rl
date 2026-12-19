"""Loading, LoRA targets and saving for the models termrl trains.

Most models (Qwen2.5, Qwen3, Llama, ...) are plain causal LMs. Some newer ones, such as Qwen3.5,
are published as vision-language checkpoints (architecture `...ForConditionalGeneration`). For those,
the whole checkpoint is loaded and saved in its original form, because that is the form vLLM serves:
a text-only copy would be a different architecture that vLLM may not support, and a LoRA adapter
trained on it would have module names vLLM does not recognize. LoRA is applied only to the language
model, and only to layers vLLM can serve LoRA on. Inputs are always text, so the vision encoder is
never used.
"""

from __future__ import annotations

import shutil
from pathlib import Path

# Language-model linear layers that get LoRA in vision-language checkpoints: attention and MLP
# projections, plus the Gated DeltaNet (linear attention) projections of Qwen3.5. vLLM serves LoRA
# on all of them (with LoRA enabled it splits Gated DeltaNet's fused input projection into
# in_proj_qkv and in_proj_z). The small gating projections in_proj_a/in_proj_b are left out.
VL_LORA_TARGETS = (r".*language_model\.layers\.\d+\.(self_attn\.(q_proj|k_proj|v_proj|o_proj)"
                   r"|mlp\.(gate_proj|up_proj|down_proj)|linear_attn\.(in_proj_qkv|in_proj_z|out_proj))")

# Files a vision-language checkpoint needs besides weights and tokenizer, so vLLM can load it.
VL_EXTRA_FILES = ("preprocessor_config.json", "video_preprocessor_config.json", "chat_template.jinja", "chat_template.json")


def is_vision_language(model_path: str) -> bool:
    from transformers import AutoConfig

    cfg = AutoConfig.from_pretrained(model_path)
    archs = getattr(cfg, "architectures", None) or []
    return hasattr(cfg, "vision_config") and any(a.endswith("ForConditionalGeneration") for a in archs)


def load_model(model_path: str, **kwargs):
    """Load `model_path` for training or merging, in the form vLLM serves it."""
    from transformers import AutoModelForCausalLM, AutoModelForImageTextToText

    cls = AutoModelForImageTextToText if is_vision_language(model_path) else AutoModelForCausalLM
    return cls.from_pretrained(model_path, **kwargs)


def lora_targets(model_path: str):
    return VL_LORA_TARGETS if is_vision_language(model_path) else "all-linear"


def backbone_and_head(model):
    """The text decoder (returns hidden states) and the LM head, for a plain or PEFT-wrapped model."""
    inner = model.get_base_model() if hasattr(model, "get_base_model") else model
    backbone = inner.get_decoder() if hasattr(inner, "get_decoder") else inner.model
    head = inner.lm_head if hasattr(inner, "lm_head") else inner.get_output_embeddings()
    return backbone, head


def save_model(model, base_path: str, out: str | Path, tokenizer=None) -> None:
    """Save a (merged) model with its tokenizer, plus the processor files a vision-language checkpoint needs."""
    from transformers import AutoTokenizer

    out = Path(out)
    model.save_pretrained(str(out), safe_serialization=True)
    (tokenizer or AutoTokenizer.from_pretrained(base_path)).save_pretrained(str(out))
    if not is_vision_language(base_path):
        return
    try:
        from transformers import AutoProcessor

        AutoProcessor.from_pretrained(base_path).save_pretrained(str(out))
    except Exception as e:  # fall back to copying the files from a local checkpoint
        print(f"Could not save the processor through transformers ({e}); copying its files instead")
    src = Path(base_path)
    if not src.is_dir():
        from huggingface_hub import snapshot_download

        src = Path(snapshot_download(base_path, allow_patterns=list(VL_EXTRA_FILES)))
    for name in VL_EXTRA_FILES:
        if (src / name).exists() and not (out / name).exists():
            shutil.copy2(src / name, out / name)
