"""Small Apple Silicon (MPS) utility helpers for PyTorch.

Import only what you need in train.py, e.g.:
    from mps_utils import get_device, sync, memory_mb, StepTimer
"""

import time

import torch


def get_device(prefer_mps: bool = True) -> torch.device:
    """Return Apple Silicon 'mps' if available, otherwise 'cpu'."""
    if prefer_mps and torch.backends.mps.is_available() and torch.backends.mps.is_built():
        return torch.device("mps")
    return torch.device("cpu")


def sync(device: torch.device) -> None:
    """Wait for all queued GPU ops to finish (required for accurate MPS timing)."""
    if device.type == "mps":
        torch.mps.synchronize()
    elif device.type == "cuda":
        torch.cuda.synchronize(device)


def memory_mb(device: torch.device) -> float:
    """Return current PyTorch GPU memory allocated, in MiB."""
    if device.type == "mps":
        return torch.mps.current_allocated_memory() / (1024 * 1024)
    if device.type == "cuda":
        return torch.cuda.memory_allocated(device) / (1024 * 1024)
    return 0.0


def empty_cache(device: torch.device) -> None:
    """Release cached allocator blocks back to macOS unified memory."""
    if device.type == "mps":
        torch.mps.empty_cache()
    elif device.type == "cuda":
        torch.cuda.empty_cache()


class StepTimer:
    """MPS-accurate wall-clock timer & step logger.

    Example:
        timer = StepTimer(device)
        for step in range(1, num_steps + 1):
            ...
            if step % 50 == 0:
                timer.log(step, loss=loss.item(), tokens=batch_size * seq_len * 50)
    """

    def __init__(self, device: torch.device) -> None:
        self.device = device
        sync(device)
        self._last_time = time.perf_counter()

    def elapsed(self) -> float:
        """Synchronize GPU, return seconds since last call, and reset timer."""
        sync(self.device)
        now = time.perf_counter()
        dt = now - self._last_time
        self._last_time = now
        return dt

    def log(
        self,
        step: int,
        loss: float,
        *,
        tokens: int | None = None,
        lr: float | None = None,
    ) -> float:
        """Sync MPS, print an accurate status line, and return elapsed seconds."""
        dt = self.elapsed()
        parts = [f"step {step:4d}", f"loss {loss:.4f}"]
        if lr is not None:
            parts.append(f"lr {lr:.2e}")
        parts.append(f"{dt * 1e3:6.1f} ms")
        if tokens is not None:
            parts.append(f"{tokens / max(dt, 1e-9):,.0f} tok/s")
        if self.device.type in {"mps", "cuda"}:
            parts.append(f"mem {memory_mb(self.device):.1f} MiB")
        print(" | ".join(parts))
        return dt
