# __PROJECT_NAME__

Plain **PyTorch Apple Silicon (MPS)** workspace scaffolded by `new-pytorch-project` — no MLX, no custom `.metal` shaders, and no boilerplate model code. Just an empty `train.py` ready for your own code plus small MPS helpers for accurate timing and memory logging.

## Files
- [`train.py`](./train.py) — blank starter script ready for your code
- [`mps_utils.py`](./mps_utils.py) — small helpers for Apple Silicon MPS (`get_device`, `sync`, `memory_mb`, `empty_cache`, `StepTimer`)
- [`tests/test_mps_utils.py`](./tests/test_mps_utils.py) — sanity test confirming MPS acceleration works
- [`Makefile`](./Makefile) — `make run`, `make test`, `make lint`, `make format`, `make typecheck`
- [`.vscode/launch.json`](./.vscode/launch.json) — Neovim DAP (`<F5>`) debug configs for `train.py`, current file, and `pytest`

## Quick Start

```bash
uv sync          # Create .venv with torch, numpy, pytest, ipython, ruff, basedpyright
make test        # Verify Apple Silicon MPS works
make run         # Run train.py with PYTORCH_ENABLE_MPS_FALLBACK=1
nvim train.py
```

## Using `mps_utils.py` in `train.py`

```python
from mps_utils import StepTimer, get_device

device = get_device()          # picks "mps" on Apple Silicon, else "cpu"
timer = StepTimer(device)      # syncs MPS before timing

# Inside your training loop:
timer.log(step=step, loss=loss.item(), tokens=batch_size * seq_len, lr=lr)
```

## Neovim Workflow & Debugging
- **Files & Outline**: `<Space>e` (or `\`) toggles the File Explorer; `<Space>cs` toggles the Document Outline (`gO` fuzzy-jumps to symbols).
- **Run & REPL**: `<F7>` (or `<Space>bP`) runs the current Python file; `<Space>rr` opens an IPython REPL and `<Space>rc` sends `# %%` cells.
- **Debugging (`nvim-dap` + `debugpy`)**:
  - `<F9>` toggles persistent breakpoints (`<Space>dB` conditional, `<Space>dl` logpoint).
  - `<F5>` starts debugging (auto-loads `.vscode/launch.json` targets with `PYTORCH_ENABLE_MPS_FALLBACK=1`).
  - `<F10>` / `<F11>` / `<F12>` step over / into / out; `<Space>de` evaluates live MPS tensors (`loss.item()`, `x.shape`, `x.device`).
  - `<Space>dP` toggles `PYTORCH_ENABLE_MPS_FALLBACK=1`; `<Space>du` toggles DAP UI.
- **Tests**: `<Space>nr` runs the nearest `pytest` test; `<Space>nd` debugs it with `debugpy`.
- **Profiling**: `<Space>aP` runs `py-spy` / `cProfile`; `<Space>aI` records Apple Instruments (`Metal System Trace` / `Time Profiler`).
