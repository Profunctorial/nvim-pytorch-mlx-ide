-- High-signal PyTorch, MLX & Apple Metal Kernel LuaSnip snippets
local ls = require 'luasnip'
local s = ls.snippet
local i = ls.insert_node
local fmt = require('luasnip.extras.fmt').fmt

local python_snippets = {
  s(
    { trig = 'mlxkernel', dscr = 'MLX mx.fast.metal_kernel inline custom Metal kernel' },
    fmt(
      [[
import mlx.core as mx

_{}_KERNEL = mx.fast.metal_kernel(
    name="{}",
    input_names=["inp"],
    output_names=["out"],
    header="""
#include <metal_stdlib>
using namespace metal;
""",
    source="""
    uint idx = thread_position_in_grid.x;
    if (idx < inp_shape[0]) {{
        {}
    }}
""",
)


def {}(x: mx.array) -> mx.array:
    outputs = _{}_KERNEL(
        inputs=[x],
        template=[("T", x.dtype)],
        grid=(x.size, 1, 1),
        threadgroup=(min(256, x.size), 1, 1),
        output_shapes=[x.shape],
        output_dtypes=[x.dtype],
    )
    return outputs[0]
]],
      {
        i(1, 'MY_OP'),
        i(2, 'my_op'),
        i(3, 'out[idx] = inp[idx];'),
        i(4, 'my_op'),
        i(5, 'MY_OP'),
      }
    )
  ),

  s(
    { trig = 'mlxload', dscr = 'Load standalone .metal file into mx.fast.metal_kernel' },
    fmt(
      [[
from pathlib import Path
import mlx.core as mx


def load_metal_kernel(
    filename: str,
    name: str,
    input_names: list[str],
    output_names: list[str],
    header: str = "",
):
    source = (Path(__file__).parent / "kernels" / filename).read_text()
    return mx.fast.metal_kernel(
        name=name,
        input_names=input_names,
        output_names=output_names,
        header=header,
        source=source,
    )
{}
]],
      { i(1) }
    )
  ),

  s(
    { trig = 'mlxbench', dscr = 'MLX GPU latency & memory bandwidth benchmark (with mx.eval)' },
    fmt(
      [[
import time
import statistics
import mlx.core as mx


def bench_mlx(fn, *args, warmup: int = 10, iters: int = 100, bytes_moved: int | None = None):
    for _ in range(warmup):
        out = fn(*args)
        mx.eval(out)
    mx.synchronize()

    times_ms: list[float] = []
    for _ in range(iters):
        t0 = time.perf_counter()
        out = fn(*args)
        mx.eval(out)
        mx.synchronize()
        times_ms.append((time.perf_counter() - t0) * 1e3)

    med = statistics.median(times_ms)
    msg = f"{}: median={{med:.3f}} ms, min={{min(times_ms):.3f}} ms"
    if bytes_moved is not None:
        gbps = (bytes_moved / 1e9) / (med / 1e3)
        msg += f", {{gbps:.1f}} GB/s"
    print(msg)
    return med
]],
      { i(1, 'kernel') }
    )
  ),

  s(
    { trig = 'mlxcapture', dscr = 'MLX Xcode Metal GPU Frame Capture (.gputrace)' },
    fmt(
      [[
# Run with MTL_CAPTURE_ENABLED=1 (or :MlxMetalCapture / <leader>aG)
trace_path = "{}"
mx.metal.start_capture(trace_path)
for _ in range(3):  # >=2 evals ensures MLX commits captured Metal command buffers
    {}
    mx.eval({})
mx.synchronize()
mx.metal.stop_capture()
print(f"Saved Metal GPU trace to {{trace_path}} (open in Xcode)")
]],
      { i(1, 'mlx_kernel.gputrace'), i(2, 'out = fn(x)'), i(3, 'out') }
    )
  ),

  s(
    { trig = 'torchmps', dscr = 'PyTorch Apple Silicon MPS/CUDA/CPU device selector + sync' },
    fmt(
      [[
import torch

device = torch.device(
    "mps" if torch.backends.mps.is_available()
    else "cuda" if torch.cuda.is_available()
    else "cpu"
)


def sync_device() -> None:
    if device.type == "mps":
        torch.mps.synchronize()
    elif device.type == "cuda":
        torch.cuda.synchronize()
{}
]],
      { i(1) }
    )
  ),

  s(
    { trig = 'torchbench', dscr = 'PyTorch MPS/CUDA/CPU inference latency benchmark' },
    fmt(
      [[
import time
import statistics
import torch


@torch.inference_mode()
def bench_torch(fn, *args, warmup: int = 10, iters: int = 100):
    def _sync():
        if torch.backends.mps.is_available():
            torch.mps.synchronize()
        elif torch.cuda.is_available():
            torch.cuda.synchronize()

    for _ in range(warmup):
        _ = fn(*args)
    _sync()

    times_ms: list[float] = []
    for _ in range(iters):
        t0 = time.perf_counter()
        _ = fn(*args)
        _sync()
        times_ms.append((time.perf_counter() - t0) * 1e3)

    med = statistics.median(times_ms)
    print(f"{}: median={{med:.3f}} ms, min={{min(times_ms):.3f}} ms")
    return med
]],
      { i(1, 'torch_op') }
    )
  ),

  s(
    { trig = 'torchprof', dscr = 'PyTorch profiler block (CPU + memory)' },
    fmt(
      [[
from torch.profiler import ProfilerActivity, profile

with profile(
    activities=[ProfilerActivity.CPU],
    record_shapes=True,
    profile_memory=True,
    with_stack=True,
) as prof:
    {}

print(prof.key_averages().table(sort_by="self_cpu_time_total", row_limit=20))
]],
      { i(1, 'out = model(x)') }
    )
  ),

  s(
    { trig = 'nnmod', dscr = 'PyTorch nn.Module boilerplate' },
    fmt(
      [[
import torch
import torch.nn as nn


class {}(nn.Module):
    def __init__(self, {}) -> None:
        super().__init__()
        {}

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return {}
]],
      { i(1, 'MyLayer'), i(2, 'dim: int'), i(3, 'self.proj = nn.Linear(dim, dim)'), i(4, 'self.proj(x)') }
    )
  ),

  s(
    { trig = 'mlxmod', dscr = 'MLX nn.Module boilerplate' },
    fmt(
      [[
import mlx.core as mx
import mlx.nn as nn


class {}(nn.Module):
    def __init__(self, {}) -> None:
        super().__init__()
        {}

    def __call__(self, x: mx.array) -> mx.array:
        return {}
]],
      { i(1, 'MyLayer'), i(2, 'dim: int'), i(3, 'self.proj = nn.Linear(dim, dim)'), i(4, 'self.proj(x)') }
    )
  ),

  s(
    { trig = 'pytestmlx', dscr = 'Pytest correctness check comparing custom MLX kernel vs reference' },
    fmt(
      [[
import pytest
import mlx.core as mx


@pytest.mark.parametrize("dtype", [mx.float32, mx.float16, mx.bfloat16])
@pytest.mark.parametrize("shape", [(64, 128), (128, 1024)])
def test_{}(dtype, shape):
    x = mx.random.normal(shape).astype(dtype)
    got = {}(x)
    expected = {}(x)
    mx.eval(got, expected)
    atol = 1e-5 if dtype == mx.float32 else 1e-2
    assert mx.allclose(got, expected, atol=atol, rtol=atol).item()
]],
      { i(1, 'custom_kernel'), i(2, 'my_kernel'), i(3, 'ref_fn') }
    )
  ),

  s(
    { trig = 'cell', dscr = 'REPL / Notebook code cell delimiter (# %%)' },
    fmt(
      [[
# %% {}
{}
]],
      { i(1, 'Cell title'), i(2) }
    )
  ),
}

local metal_snippets = {
  s(
    { trig = 'mkernel', dscr = 'Metal compute kernel with buffer bindings & thread_position_in_grid' },
    fmt(
      [[
#include <metal_stdlib>
using namespace metal;

kernel void {}(
    device const float* inp [[buffer(0)]],
    device float* out [[buffer(1)]],
    constant uint& n [[buffer(2)]],
    uint tid [[thread_position_in_grid]]
) {{
    if (tid >= n) return;
    {}
}}
]],
      { i(1, 'my_kernel'), i(2, 'out[tid] = inp[tid];') }
    )
  ),

  s(
    { trig = 'msimd', dscr = 'Apple Silicon 32-wide SIMD-group + threadgroup reduction' },
    fmt(
      [[
threadgroup float smem[32];
float val = {};
val = simd_sum(val);
if (simd_lane == 0) {{
    smem[simd_id] = val;
}}
threadgroup_barrier(mem_flags::mem_threadgroup);
float total = (tid < 32) ? smem[tid] : 0.0f;
total = simd_sum(total);
{}
]],
      { i(1, 'local_acc'), i(2) }
    )
  ),

  s(
    { trig = 'mmma', dscr = 'Apple Silicon simdgroup_float8x8 hardware matrix multiply-accumulate' },
    fmt(
      [[
simdgroup_float8x8 a_frag, b_frag, c_frag = simdgroup_float8x8(0.0f);
simdgroup_load(a_frag, {}, {});
simdgroup_load(b_frag, {}, {});
simdgroup_multiply_accumulate(c_frag, a_frag, b_frag, c_frag);
simdgroup_store(c_frag, {}, {});
]],
      { i(1, 'A_tile'), i(2, 'K'), i(3, 'B_tile'), i(4, 'N'), i(5, 'C_tile'), i(6, 'N') }
    )
  ),

  s(
    { trig = 'mbarrier', dscr = 'Metal threadgroup memory barrier' },
    fmt('threadgroup_barrier(mem_flags::mem_{});{}', { i(1, 'threadgroup'), i(2) })
  ),

  s(
    { trig = 'mlxbody', dscr = 'MLX mx.fast.metal_kernel body snippet (loaded via Path.read_text)' },
    fmt(
      [[
// mlx:body
uint elem = thread_position_in_grid.x;
uint n = inp_shape[0];
if (elem < n) {{
    T val = inp[elem];
    out[elem] = {};
}}
]],
      { i(1, 'val') }
    )
  ),
}

ls.add_snippets('python', python_snippets)
ls.add_snippets('metal', metal_snippets)
ls.add_snippets('cpp', metal_snippets)
