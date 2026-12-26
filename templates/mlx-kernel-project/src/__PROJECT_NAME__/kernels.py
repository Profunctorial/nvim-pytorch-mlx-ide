# %% Setup & imports
import statistics
import time
from collections.abc import Callable
from pathlib import Path
from typing import Any, cast

import mlx.core as mx

KERNELS_DIR = Path(__file__).resolve().parents[2] / "kernels"
MetalKernelFn = Callable[..., list[mx.array]]

# 1. Custom MLX kernel loaded from standalone `kernels/rms_norm_body.metal`
_RMSNORM_KERNEL = cast(
    MetalKernelFn,
    mx.fast.metal_kernel(
        name="simd_rmsnorm",
        input_names=["inp", "weight"],
        output_names=["out"],
        source=(KERNELS_DIR / "rms_norm_body.metal").read_text(),
    ),
)

# 2. Inline Metal kernel (syntax-highlighted inside Python via Treesitter injection!)
_SILU_MUL_KERNEL = cast(
    MetalKernelFn,
    mx.fast.metal_kernel(
        name="fused_silu_mul",
        input_names=["gate", "up"],
        output_names=["out"],
        source="""
    uint idx = thread_position_in_grid.x;
    if (idx < gate_shape[0]) {
        float g = float(gate[idx]);
        float u = float(up[idx]);
        float silu = g / (1.0f + metal::fast::exp(-g));
        out[idx] = T(silu * u);
    }
""",
    ),
)


def rmsnorm_mlx(x: mx.array, weight: mx.array) -> mx.array:
    """Apply custom Apple Silicon SIMD-group RMSNorm kernel on the last dimension."""
    orig_shape = x.shape
    cols = orig_shape[-1]
    rows = x.size // cols
    x2d = x.reshape(rows, cols)

    tg = min(256, max(32, ((cols + 31) // 32) * 32))
    out = _RMSNORM_KERNEL(
        inputs=[x2d, weight],
        template=[("T", x.dtype), ("COLS", cols)],
        grid=(rows * tg, 1, 1),
        threadgroup=(tg, 1, 1),
        output_shapes=[x2d.shape],
        output_dtypes=[x.dtype],
    )[0]
    return out.reshape(orig_shape)


def silu_mul_mlx(gate: mx.array, up: mx.array) -> mx.array:
    """Fused SwiGLU activation: silu(gate) * up in a single Metal dispatch."""
    n = gate.size
    tg = min(256, n)
    out = _SILU_MUL_KERNEL(
        inputs=[gate.reshape(-1), up.reshape(-1)],
        template=[("T", gate.dtype)],
        grid=(n, 1, 1),
        threadgroup=(tg, 1, 1),
        output_shapes=[(n,)],
        output_dtypes=[gate.dtype],
    )[0]
    return out.reshape(gate.shape)


# %% Quick latency & memory bandwidth benchmark (send with <leader>rc or run with <F7> / <leader>ak)
def bench_mlx(
    name: str,
    fn: Callable[..., Any],
    *args: Any,
    bytes_moved: int,
    warmup: int = 10,
    iters: int = 100,
) -> float:
    for _ in range(warmup):
        y = fn(*args)
        mx.eval(y)
    mx.synchronize()

    times_ms: list[float] = []
    for _ in range(iters):
        t0 = time.perf_counter()
        y = fn(*args)
        mx.eval(y)
        mx.synchronize()
        times_ms.append((time.perf_counter() - t0) * 1e3)

    med = statistics.median(times_ms)
    gbps = (bytes_moved / 1e9) / (med / 1e3)
    print(f"{name:24s} | median={med:6.3f} ms | min={min(times_ms):6.3f} ms | {gbps:6.1f} GB/s")
    return med


if __name__ == "__main__":
    shape = (2048, 4096)
    x = mx.random.normal(shape).astype(mx.float16)
    w = mx.ones((shape[-1],), dtype=mx.float16)
    mx.eval(x, w)

    # Read x + write out (weight is tiny & cached)
    bytes_io = 2 * x.nbytes
    bench_mlx("custom rmsnorm_mlx", rmsnorm_mlx, x, w, bytes_moved=bytes_io)
    bench_mlx("mx.fast.rms_norm", mx.fast.rms_norm, x, w, 1e-6, bytes_moved=bytes_io)

    gate = mx.random.normal(shape).astype(mx.float16)
    up = mx.random.normal(shape).astype(mx.float16)
    mx.eval(gate, up)
    bench_mlx("custom silu_mul_mlx", silu_mul_mlx, gate, up, bytes_moved=3 * gate.nbytes)
    bench_mlx(
        "mlx unfused silu*up",
        lambda g, u: (g * mx.sigmoid(g)) * u,
        gate,
        up,
        bytes_moved=3 * gate.nbytes,
    )
