"""Benchmark Apple Silicon MPS vs CPU latency/throughput & run torch.profiler.

Usage:
    make bench                  # Compare MPS vs CPU inference latency & tok/s
    make profile                # Run torch.profiler op breakdown + Chrome/Perfetto trace
    uv run python scripts/bench_mps.py --dtype bf16 --iters 50
"""

import argparse
import statistics
import time
from pathlib import Path

import torch

from __PROJECT_NAME__.device import (
    autocast_ctx,
    device_summary,
    get_device,
    memory_stats_mb,
    sync_device,
)
from __PROJECT_NAME__.model import MiniTransformer, ModelConfig


@torch.inference_mode()
def benchmark_device(
    device: torch.device,
    cfg: ModelConfig,
    batch_size: int,
    seq_len: int,
    amp_dtype: torch.dtype,
    warmup: int,
    iters: int,
) -> float:
    model = MiniTransformer(cfg).to(device).eval()
    tokens = torch.randint(0, cfg.vocab_size, (batch_size, seq_len), device=device)

    for _ in range(warmup):
        with autocast_ctx(device, amp_dtype):
            _ = model(tokens)
    sync_device(device)

    times_ms: list[float] = []
    for _ in range(iters):
        t0 = time.perf_counter()
        with autocast_ctx(device, amp_dtype):
            _ = model(tokens)
        sync_device(device)
        times_ms.append((time.perf_counter() - t0) * 1e3)

    med_ms = statistics.median(times_ms)
    tok_per_s = (batch_size * seq_len) / (med_ms / 1e3)
    mem = memory_stats_mb(device)
    print(
        f"{device.type:4s} ({str(amp_dtype).replace('torch.', ''):8s}) | "
        f"median={med_ms:6.2f} ms | min={min(times_ms):6.2f} ms | "
        f"{tok_per_s:9,.0f} tok/s | alloc={mem['allocated_mb']:5.1f} MiB"
    )
    return med_ms


def run_profiler(
    device: torch.device,
    cfg: ModelConfig,
    batch_size: int,
    seq_len: int,
    amp_dtype: torch.dtype,
) -> None:
    model = MiniTransformer(cfg).to(device).eval()
    tokens = torch.randint(0, cfg.vocab_size, (batch_size, seq_len), device=device)

    # Warm up MPS graph / allocator
    with torch.inference_mode(), autocast_ctx(device, amp_dtype):
        _ = model(tokens)
    sync_device(device)

    traces_dir = Path("traces")
    traces_dir.mkdir(exist_ok=True)
    trace_file = traces_dir / "pytorch_mps_profile.json"

    with (
        torch.profiler.profile(
            activities=[torch.profiler.ProfilerActivity.CPU],
            record_shapes=True,
            profile_memory=True,
        ) as prof,
        torch.inference_mode(),
        autocast_ctx(device, amp_dtype),
    ):
        for _ in range(5):
            _ = model(tokens)
            sync_device(device)

    print(prof.key_averages().table(sort_by="self_cpu_time_total", row_limit=15))
    prof.export_chrome_trace(str(trace_file))
    print(f"Exported Chrome/Perfetto trace -> {trace_file.resolve()} (open at https://ui.perfetto.dev)")


def main() -> None:
    parser = argparse.ArgumentParser(description="Benchmark & profile PyTorch on Apple Silicon MPS")
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--seq-len", type=int, default=256)
    parser.add_argument("--warmup", type=int, default=5)
    parser.add_argument("--iters", type=int, default=30)
    parser.add_argument("--dtype", choices=["fp32", "bf16", "fp16"], default="bf16")
    parser.add_argument(
        "--profile",
        action="store_true",
        help="Run torch.profiler & export JSON trace",
    )
    args = parser.parse_args()

    amp_dtype = {
        "fp32": torch.float32,
        "bf16": torch.bfloat16,
        "fp16": torch.float16,
    }[args.dtype]

    cfg = ModelConfig(max_seq_len=max(256, args.seq_len), d_model=512, n_heads=8, n_layers=6)
    mps_dev = get_device(prefer_mps=True)
    print(device_summary(mps_dev))

    if args.profile:
        run_profiler(mps_dev, cfg, args.batch_size, args.seq_len, amp_dtype)
        return

    cpu_ms = benchmark_device(
        torch.device("cpu"),
        cfg,
        args.batch_size,
        args.seq_len,
        torch.float32,
        args.warmup,
        args.iters,
    )
    if mps_dev.type == "mps":
        mps_ms = benchmark_device(
            mps_dev, cfg, args.batch_size, args.seq_len, amp_dtype, args.warmup, args.iters
        )
        print(f"MPS speedup over CPU: {cpu_ms / mps_ms:.2f}x")


if __name__ == "__main__":
    main()
