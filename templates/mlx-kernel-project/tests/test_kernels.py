import mlx.core as mx
import numpy as np
import pytest
import torch
import torch.nn.functional as F

from __PROJECT_NAME__.kernels import rmsnorm_mlx, silu_mul_mlx


@pytest.mark.parametrize("dtype", [mx.float32, mx.float16, mx.bfloat16])
@pytest.mark.parametrize("shape", [(16, 128), (64, 1024), (4, 32, 512)])
def test_rmsnorm_matches_mlx_and_pytorch(dtype, shape):
    mx.random.seed(0)
    x = mx.random.normal(shape).astype(dtype)
    w = mx.random.normal((shape[-1],)).astype(dtype)

    got = rmsnorm_mlx(x, w)
    ref_mlx = mx.fast.rms_norm(x, w, 1e-6)
    mx.eval(got, ref_mlx)

    atol = 1e-4 if dtype == mx.float32 else 1.5e-2
    assert mx.allclose(got, ref_mlx, atol=atol, rtol=atol).item()

    # Cross-check against PyTorch (using Apple Silicon MPS when available)
    device = torch.device("mps" if torch.backends.mps.is_available() else "cpu")
    x_pt = torch.from_numpy(np.array(x.astype(mx.float32))).to(device)
    w_pt = torch.from_numpy(np.array(w.astype(mx.float32))).to(device)
    ref_pt = F.rms_norm(x_pt, (shape[-1],), weight=w_pt, eps=1e-6).cpu().numpy()

    np.testing.assert_allclose(np.array(got.astype(mx.float32)), ref_pt, atol=atol, rtol=atol)


@pytest.mark.parametrize("dtype", [mx.float32, mx.float16])
def test_silu_mul_matches_pytorch(dtype):
    mx.random.seed(42)
    shape = (128, 512)
    gate = mx.random.normal(shape).astype(dtype)
    up = mx.random.normal(shape).astype(dtype)

    got = silu_mul_mlx(gate, up)
    mx.eval(got)

    gate_pt = torch.from_numpy(np.array(gate.astype(mx.float32)))
    up_pt = torch.from_numpy(np.array(up.astype(mx.float32)))
    ref_pt = (F.silu(gate_pt) * up_pt).numpy()

    atol = 1e-4 if dtype == mx.float32 else 1e-2
    np.testing.assert_allclose(np.array(got.astype(mx.float32)), ref_pt, atol=atol, rtol=atol)
