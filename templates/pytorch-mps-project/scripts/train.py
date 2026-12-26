"""Sample Apple Silicon MPS training loop with debugging & anomaly detection support.

Try debugging this file in Neovim:
  1. Place a breakpoint on `loss = model.compute_loss(...)` with `<F9>`
  2. Or set a conditional breakpoint with `<leader>dB` (e.g. `step == 5`)
  3. Press `<F5>` and pick "PyTorch MPS: Debug Training Loop (scripts/train.py)"
  4. Use `<leader>de` to inspect live MPS tensors (e.g. `loss.item()`, `logits.shape`)
"""

import argparse
import math
import time

import torch

from __PROJECT_NAME__.device import (
    autocast_ctx,
    device_summary,
    get_device,
    memory_stats_mb,
    sync_device,
)
from __PROJECT_NAME__.model import MiniTransformer, ModelConfig


def make_synthetic_batch(
    batch_size: int,
    seq_len: int,
    vocab_size: int,
    device: torch.device,
) -> tuple[torch.Tensor, torch.Tensor]:
    """Generate a learnable repeating-pattern sequence batch on the target device."""
    period = 16
    base = torch.randint(0, vocab_size, (batch_size, period), device=device)
    reps = math.ceil((seq_len + 1) / period)
    full = base.repeat(1, reps)[:, : seq_len + 1]
    return full[:, :-1].contiguous(), full[:, 1:].contiguous()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Train MiniTransformer on Apple Silicon MPS")
    parser.add_argument("--steps", type=int, default=40)
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--seq-len", type=int, default=128)
    parser.add_argument("--lr", type=float, default=3e-3)
    parser.add_argument("--dtype", choices=["fp32", "bf16", "fp16"], default="bf16")
    parser.add_argument("--cpu", action="store_true", help="Force CPU instead of MPS")
    parser.add_argument(
        "--detect-anomaly",
        action="store_true",
        help="Enable torch.autograd.set_detect_anomaly(True) for NaN/Inf backprop debugging",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    torch.manual_seed(0)

    if args.detect_anomaly:
        torch.autograd.set_detect_anomaly(True)

    device = get_device(prefer_mps=not args.cpu)
    amp_dtype = {
        "fp32": torch.float32,
        "bf16": torch.bfloat16,
        "fp16": torch.float16,
    }[args.dtype]

    print(f"{device_summary(device)} | amp={args.dtype} | anomaly={args.detect_anomaly}")

    cfg = ModelConfig(max_seq_len=max(256, args.seq_len))
    model = MiniTransformer(cfg).to(device)
    optimizer = torch.optim.AdamW(model.parameters(), lr=args.lr, weight_decay=0.01)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=args.steps)

    model.train()
    t_start = time.perf_counter()

    for step in range(1, args.steps + 1):
        input_ids, targets = make_synthetic_batch(
            args.batch_size, args.seq_len, cfg.vocab_size, device
        )

        optimizer.zero_grad(set_to_none=True)
        with autocast_ctx(device, amp_dtype):
            loss = model.compute_loss(input_ids, targets)

        loss.backward()
        grad_norm = torch.nn.utils.clip_grad_norm_(model.parameters(), max_norm=1.0)
        optimizer.step()
        scheduler.step()

        if step == 1 or step % 10 == 0 or step == args.steps:
            sync_device(device)
            elapsed = time.perf_counter() - t_start
            tok_s = (step * args.batch_size * args.seq_len) / max(elapsed, 1e-6)
            mem = memory_stats_mb(device)
            print(
                f"step {step:3d}/{args.steps} | loss={loss.item():.4f} "
                f"| grad_norm={float(grad_norm):.3f} | lr={scheduler.get_last_lr()[0]:.2e} "
                f"| {tok_s:,.0f} tok/s | alloc={mem['allocated_mb']:.1f} MiB"
            )


if __name__ == "__main__":
    main()
