import pytest
import torch

from __PROJECT_NAME__.device import autocast_ctx, get_device, sync_device
from __PROJECT_NAME__.model import MiniTransformer, ModelConfig


def _small_config() -> ModelConfig:
    return ModelConfig(vocab_size=128, max_seq_len=64, d_model=64, n_heads=4, n_layers=2)


def test_mps_device_available_on_apple_silicon() -> None:
    device = get_device()
    assert device.type in {"mps", "cuda", "cpu"}
    if torch.backends.mps.is_built():
        assert torch.backends.mps.is_available()
        assert device.type == "mps"


@pytest.mark.parametrize("amp_dtype", [torch.float32, torch.float16, torch.bfloat16])
def test_forward_shapes_and_finite_on_accelerator(amp_dtype: torch.dtype) -> None:
    device = get_device()
    cfg = _small_config()
    model = MiniTransformer(cfg).to(device).eval()
    tokens = torch.randint(0, cfg.vocab_size, (4, 32), device=device)

    with torch.inference_mode(), autocast_ctx(device, amp_dtype):
        logits = model(tokens)
    sync_device(device)

    assert logits.shape == (4, 32, cfg.vocab_size)
    assert torch.isfinite(logits).all()


def test_mps_matches_cpu_numerically() -> None:
    if not torch.backends.mps.is_available():
        pytest.skip("MPS not available")

    torch.manual_seed(42)
    cfg = _small_config()
    cpu_model = MiniTransformer(cfg).eval()
    mps_model = MiniTransformer(cfg).eval()
    mps_model.load_state_dict(cpu_model.state_dict())
    mps_model = mps_model.to("mps")

    tokens_cpu = torch.randint(0, cfg.vocab_size, (2, 24))
    tokens_mps = tokens_cpu.to("mps")

    with torch.inference_mode():
        out_cpu = cpu_model(tokens_cpu)
        out_mps = mps_model(tokens_mps).cpu()

    torch.testing.assert_close(out_mps, out_cpu, atol=1e-4, rtol=1e-4)


def test_backward_gradients_are_finite_on_accelerator() -> None:
    device = get_device()
    torch.manual_seed(7)
    cfg = _small_config()
    model = MiniTransformer(cfg).to(device).train()

    inputs = torch.randint(0, cfg.vocab_size, (4, 16), device=device)
    targets = torch.randint(0, cfg.vocab_size, (4, 16), device=device)

    loss = model.compute_loss(inputs, targets)
    loss.backward()
    sync_device(device)

    assert torch.isfinite(loss)
    for name, param in model.named_parameters():
        assert param.grad is not None, f"Missing gradient for {name}"
        assert torch.isfinite(param.grad).all(), f"Non-finite gradient in {name}"
        assert param.grad.abs().sum().item() > 0.0, f"Zero gradient in {name}"


def test_greedy_generation_extends_sequence() -> None:
    device = get_device()
    cfg = _small_config()
    model = MiniTransformer(cfg).to(device)
    prompt = torch.randint(0, cfg.vocab_size, (2, 8), device=device)

    out = model.generate(prompt, max_new_tokens=6)
    sync_device(device)

    assert out.shape == (2, 14)
    assert out.device.type == device.type
    assert torch.equal(out[:, :8], prompt)
