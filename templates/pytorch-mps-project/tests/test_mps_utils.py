import torch

from mps_utils import StepTimer, empty_cache, get_device, memory_mb, sync


def test_mps_device_and_helpers() -> None:
    device = get_device()
    assert device.type == ("mps" if torch.backends.mps.is_available() else "cpu")

    x = torch.randn((256, 256), device=device)
    y = x @ x.T
    sync(device)

    assert y.shape == (256, 256)
    assert torch.isfinite(y).all()
    if device.type == "mps":
        assert memory_mb(device) > 0.0

    del x, y
    empty_cache(device)


def test_step_timer_logs_and_returns_elapsed() -> None:
    device = get_device()
    timer = StepTimer(device)
    _ = torch.randn((64, 64), device=device) @ torch.randn((64, 64), device=device)
    dt = timer.log(step=1, loss=2.5, tokens=1024, lr=1e-3)
    assert dt >= 0.0
