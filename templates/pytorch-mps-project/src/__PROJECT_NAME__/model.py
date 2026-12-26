"""Pure PyTorch pre-norm Transformer accelerated by Apple Silicon MPS.

Uses PyTorch native fused primitives (F.scaled_dot_product_attention, nn.RMSNorm,
SwiGLU) with zero custom Metal/MLX code.

Tip: Use `# %%` cells with `<leader>rr` / `<leader>rc` in Neovim to experiment
interactively in the IPython REPL, or `<F9>` + `<F5>` to step through forward().
"""

# %% Imports & configuration
from dataclasses import dataclass

import torch
import torch.nn as nn
import torch.nn.functional as F

from __PROJECT_NAME__.device import device_summary, get_device, memory_stats_mb, sync_device


@dataclass(frozen=True)
class ModelConfig:
    vocab_size: int = 2048
    max_seq_len: int = 256
    d_model: int = 256
    n_heads: int = 4
    n_layers: int = 4
    mlp_ratio: float = 8.0 / 3.0
    dropout: float = 0.0

    @property
    def head_dim(self) -> int:
        if self.d_model % self.n_heads != 0:
            raise ValueError(
                f"d_model ({self.d_model}) must be divisible by n_heads ({self.n_heads})"
            )
        return self.d_model // self.n_heads

    @property
    def mlp_hidden(self) -> int:
        raw = int(self.d_model * self.mlp_ratio)
        # Round up to a multiple of 64 for Apple Silicon matrix tile alignment
        return ((raw + 63) // 64) * 64


# %% Core PyTorch modules (MPS-friendly fused ops)
class SwiGLU(nn.Module):
    """Gated MLP: down(silu(gate(x)) * up(x))."""

    def __init__(self, d_model: int, hidden_dim: int) -> None:
        super().__init__()
        self.gate_proj = nn.Linear(d_model, hidden_dim, bias=False)
        self.up_proj = nn.Linear(d_model, hidden_dim, bias=False)
        self.down_proj = nn.Linear(hidden_dim, d_model, bias=False)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.down_proj(F.silu(self.gate_proj(x)) * self.up_proj(x))


class CausalSelfAttention(nn.Module):
    """Multi-head causal self-attention backed by PyTorch SDPA on MPS."""

    def __init__(self, cfg: ModelConfig) -> None:
        super().__init__()
        self.n_heads = cfg.n_heads
        self.head_dim = cfg.head_dim
        self.dropout = cfg.dropout
        self.qkv = nn.Linear(cfg.d_model, 3 * cfg.d_model, bias=False)
        self.out_proj = nn.Linear(cfg.d_model, cfg.d_model, bias=False)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        bsz, seq_len, d_model = x.shape
        qkv = self.qkv(x).view(bsz, seq_len, 3, self.n_heads, self.head_dim)
        q, k, v = qkv.unbind(dim=2)
        q = q.transpose(1, 2)
        k = k.transpose(1, 2)
        v = v.transpose(1, 2)

        attn_out = F.scaled_dot_product_attention(
            q,
            k,
            v,
            dropout_p=self.dropout if self.training else 0.0,
            is_causal=True,
        )
        attn_out = attn_out.transpose(1, 2).contiguous().view(bsz, seq_len, d_model)
        return self.out_proj(attn_out)


class TransformerBlock(nn.Module):
    """Pre-RMSNorm Transformer block."""

    def __init__(self, cfg: ModelConfig) -> None:
        super().__init__()
        self.norm1 = nn.RMSNorm(cfg.d_model, eps=1e-6)
        self.attn = CausalSelfAttention(cfg)
        self.norm2 = nn.RMSNorm(cfg.d_model, eps=1e-6)
        self.mlp = SwiGLU(cfg.d_model, cfg.mlp_hidden)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        x = x + self.attn(self.norm1(x))
        x = x + self.mlp(self.norm2(x))
        return x


class MiniTransformer(nn.Module):
    """Compact causal language model for Apple Silicon MPS training & inference."""

    def __init__(self, cfg: ModelConfig) -> None:
        super().__init__()
        self.cfg = cfg
        self.tok_emb = nn.Embedding(cfg.vocab_size, cfg.d_model)
        self.pos_emb = nn.Embedding(cfg.max_seq_len, cfg.d_model)
        self.blocks = nn.ModuleList([TransformerBlock(cfg) for _ in range(cfg.n_layers)])
        self.final_norm = nn.RMSNorm(cfg.d_model, eps=1e-6)
        self.lm_head = nn.Linear(cfg.d_model, cfg.vocab_size, bias=False)
        # Tie input & output embeddings
        self.lm_head.weight = self.tok_emb.weight

    def forward(self, input_ids: torch.Tensor) -> torch.Tensor:
        bsz, seq_len = input_ids.shape
        if seq_len > self.cfg.max_seq_len:
            raise ValueError(f"seq_len {seq_len} exceeds max_seq_len {self.cfg.max_seq_len}")
        positions = torch.arange(seq_len, device=input_ids.device).unsqueeze(0).expand(bsz, -1)
        x = self.tok_emb(input_ids) + self.pos_emb(positions)
        for block in self.blocks:
            x = block(x)
        return self.lm_head(self.final_norm(x))

    def compute_loss(self, input_ids: torch.Tensor, targets: torch.Tensor) -> torch.Tensor:
        logits = self.forward(input_ids)
        return F.cross_entropy(logits.reshape(-1, logits.size(-1)), targets.reshape(-1))

    @torch.inference_mode()
    def generate(self, prompt_ids: torch.Tensor, max_new_tokens: int = 16) -> torch.Tensor:
        """Greedy autoregressive generation."""
        self.eval()
        ids = prompt_ids
        for _ in range(max_new_tokens):
            ctx = ids[:, -self.cfg.max_seq_len :]
            logits = self.forward(ctx)
            next_tok = logits[:, -1, :].argmax(dim=-1, keepdim=True)
            ids = torch.cat([ids, next_tok], dim=1)
        return ids


# %% Quick MPS smoke test (run with <F7>, <leader>bP, or send cell via <leader>rc)
if __name__ == "__main__":
    device = get_device()
    print(device_summary(device))

    cfg = ModelConfig()
    model = MiniTransformer(cfg).to(device)
    tokens = torch.randint(0, cfg.vocab_size, (4, 64), device=device)
    logits = model(tokens)
    sync_device(device)

    n_params = sum(p.numel() for p in model.parameters())
    mem = memory_stats_mb(device)
    print(
        f"params={n_params:,} | logits={tuple(logits.shape)} ({logits.dtype}) "
        f"| mps_alloc={mem['allocated_mb']:.1f} MiB"
    )
