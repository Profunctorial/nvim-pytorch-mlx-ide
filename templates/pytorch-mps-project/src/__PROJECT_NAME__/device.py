"""Apple Silicon (MPS) device, synchronization, autocast, and memory helpers for PyTorch."""

from contextlib import AbstractContextManager, nullcontext

import torch


def get_device(prefer_mps: bool = True) -> torch.device:
    """Select Apple Silicon MPS when available, else CUDA, else CPU."""
    if prefer_mps and torch.backends.mps.is_available() and torch.backends.mps.is_built():
        return torch.device("mps")
    if torch.cuda.is_available():
        return torch.device("cuda")
    return torch.device("cpu")


def sync_device(device: torch.device) -> None:
    """Block CPU until all queued GPU ops finish (essential for accurate MPS timing)."""
    if device.type == "mps":
        torch.mps.synchronize()
    elif device.type == "cuda":
        torch.cuda.synchronize(device)


def empty_cache(device: torch.device) -> None:
    """Release cached allocator blocks back to macOS unified memory / GPU driver."""
    if device.type == "mps":
        torch.mps.empty_cache()
    elif device.type == "cuda":
        torch.cuda.empty_cache()


def memory_stats_mb(device: torch.device) -> dict[str, float]:
    """Return current GPU memory footprint in MiB."""
    mib = 1024.0 * 1024.0
    if device.type == "mps":
        return {
            "allocated_mb": torch.mps.current_allocated_memory() / mib,
            "driver_mb": torch.mps.driver_allocated_memory() / mib,
        }
    if device.type == "cuda":
        return {
            "allocated_mb": torch.cuda.memory_allocated(device) / mib,
            "reserved_mb": torch.cuda.memory_reserved(device) / mib,
        }
    return {"allocated_mb": 0.0}


def autocast_ctx(
    device: torch.device,
    dtype: torch.dtype | None = torch.bfloat16,
) -> AbstractContextManager[object]:
    """Return a safe mixed-precision autocast context for MPS, CUDA, or CPU."""
    if dtype is None or dtype == torch.float32:
        return nullcontext()
    if device.type in {"mps", "cuda", "cpu"}:
        return torch.autocast(device_type=device.type, dtype=dtype)
    return nullcontext()


def device_summary(device: torch.device) -> str:
    """Human-readable summary of PyTorch version & active accelerator."""
    parts = [f"torch={torch.__version__}", f"device={device}"]
    if device.type == "mps":
        parts.append("backend=Apple Silicon MPS")
    elif device.type == "cuda":
        parts.append(f"gpu={torch.cuda.get_device_name(device)}")
    return " | ".join(parts)
