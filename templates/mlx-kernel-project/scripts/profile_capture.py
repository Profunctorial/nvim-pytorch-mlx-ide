"""Capture an Apple Metal GPU Frame Trace (.gputrace) for Xcode's Metal Debugger.

Run from Neovim with `<leader>aG` (`:MlxMetalCapture`) or from terminal:
    MTL_CAPTURE_ENABLED=1 uv run python scripts/profile_capture.py
    open rmsnorm.gputrace
"""

import shutil
from pathlib import Path

import mlx.core as mx

from __PROJECT_NAME__.kernels import rmsnorm_mlx, silu_mul_mlx


def main() -> None:
    trace_path = Path("rmsnorm.gputrace")
    if trace_path.exists():
        shutil.rmtree(trace_path)

    x = mx.random.normal((1024, 4096)).astype(mx.float16)
    w = mx.ones((4096,), dtype=mx.float16)
    gate = mx.random.normal((1024, 4096)).astype(mx.float16)
    up = mx.random.normal((1024, 4096)).astype(mx.float16)
    mx.eval(x, w, gate, up)

    # Warm up JIT shader compilation before capturing
    mx.eval(rmsnorm_mlx(x, w), silu_mul_mlx(gate, up))
    mx.synchronize()

    mx.metal.start_capture(str(trace_path))
    # Run multiple evals inside the capture scope so MLX rotates onto a captured
    # Metal command buffer (a single eval can land on a pre-existing uncaptured
    # command buffer, leaving Xcode with only Memory and no compute dispatches).
    for _ in range(3):
        y1 = rmsnorm_mlx(x, w)
        y2 = silu_mul_mlx(gate, up)
        mx.eval(y1, y2)
    mx.synchronize()
    mx.metal.stop_capture()

    print(f"Captured Metal GPU trace -> {trace_path.resolve()}")


if __name__ == "__main__":
    main()
