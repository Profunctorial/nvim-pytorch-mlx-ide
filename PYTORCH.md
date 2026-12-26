# Pure PyTorch on Apple Silicon (MPS) Guide

This guide covers the **plain PyTorch** workflow in `nvim-pytorch-mlx-ide` — using Apple Silicon's GPU via PyTorch's native **MPS (Metal Performance Shaders)** backend, with **no MLX, no custom `.metal` shaders, and no pre-built model boilerplate**.

---

## 1. Create a Plain PyTorch MPS Project

```bash
new-pytorch-project ~/Documents/GitHub/my_pytorch_app --sync
cd ~/Documents/GitHub/my_pytorch_app
make test     # Verify Apple Silicon MPS & mps_utils helpers
make run      # Run train.py with PYTORCH_ENABLE_MPS_FALLBACK=1
nvim train.py
```

`new-pytorch-project` scaffolds a minimal, clean folder:
- `train.py` — empty starter file ready for your own code
- `mps_utils.py` — small Apple Silicon MPS helpers (`get_device`, `sync`, `memory_mb`, `empty_cache`, `StepTimer`)
- `tests/test_mps_utils.py` — sanity test confirming MPS acceleration & logging work
- `pyproject.toml` — `torch` + `numpy` plus dev tools (`pytest`, `ipython`, `ruff`, `basedpyright`), managed by `uv`
- `.vscode/launch.json` — preconfigured Neovim DAP (`debugpy`) & VS Code debug targets (`train.py`, current file, `pytest`) with `PYTORCH_ENABLE_MPS_FALLBACK=1`
- `Makefile` — `setup`, `run`, `test`, `lint`, `format`, `typecheck`

Add any extra packages anytime with `uv add <pkg>` (e.g. `uv add tiktoken matplotlib`).

---

## 2. Apple Silicon MPS Utilities (`mps_utils.py`)

Import only what you need inside `train.py`:

```python
from mps_utils import StepTimer, get_device

device = get_device()          # picks "mps" on Apple Silicon, else "cpu"
timer = StepTimer(device)      # syncs MPS before reading the wall clock

# Inside your training loop:
timer.log(step=step, loss=loss.item(), tokens=batch_size * seq_len, lr=lr)
```

| Helper / Pattern | Why It Matters on Apple Silicon |
|---|---|
| `get_device()` | Picks `torch.device("mps")` automatically when available |
| `PYTORCH_ENABLE_MPS_FALLBACK=1` | Falls back to CPU automatically for rare ops lacking an MPS kernel instead of crashing |
| `sync(device)` (`torch.mps.synchronize()`) | Required before stopping timers — MPS dispatches GPU work asynchronously |
| `memory_mb(device)` / `empty_cache(device)` | Tracks live PyTorch GPU memory (`torch.mps.current_allocated_memory()`) and frees cached blocks |
| `StepTimer(device)` | Combines `sync`, elapsed ms, `tok/s`, and MiB memory into one clean log call |

---

## 3. Navigation, LSP, Formatting & VirtualEnv

- **File Explorer & Outline**:
  - `<Space>e` or `\` — toggle left File Explorer (`neo-tree`).
  - `<Space>cs` — toggle right Document Outline (`trouble` symbols: classes, methods, globals).
  - `gO` — fuzzy-search symbols in current file · `<Space>;` — interactive top breadcrumbs (`dropbar`).
- **Python Environment**:
  - `.venv/bin/python` is auto-detected for `basedpyright`, `ruff`, `debugpy`, `neotest-python`, and `iron.nvim` (shown in the bottom statusline).
  - Press `<Space>vs` (`:VenvSelect`) to switch virtual environments anytime.
- **LSP & Formatting**:
  - `basedpyright` provides type inference, inlay hints (`<Space>th`), go-to-definition (`gd`), references (`gr`), hover (`K`), and rename (`grn`).
  - `ruff` runs automatically on save (`ruff_organize_imports` + `ruff_format`), or manually via `<Space>f`.
  - Workspace checks: `<Space>ar` (`ruff check`) and `<Space>ap` (`basedpyright`) send findings into Trouble.

---

## 4. Running & Interactive `# %%` REPL

- **Run current file**: `<F7>` or `<Space>bP` runs the open `.py` file via `.venv` in Overseer (or `<Space>bm` / `<Space>bM` to run `Makefile` targets).
- **Interactive IPython REPL (`iron.nvim`)**:
  - `<Space>rr` — toggle IPython REPL split using your `.venv`.
  - `<Space>rc` — send the current `# %%` cell · `<Space>rn` — send cell and move to next.
  - `<Space>rv` — send visual selection · `<Space>rf` — send whole file · `<Space>rR` — restart REPL.

---

## 5. Debugging PyTorch & MPS Tensors (`nvim-dap` + `debugpy`)

### Breakpoints & Stepping
| Keymap | Action |
|---|---|
| `<F9>` / `<Space>db` | Toggle **persistent breakpoint** (saved across Neovim restarts) |
| `<Space>dB` | Set **conditional breakpoint** (e.g. `step == 5`, `loss.item() > 5.0`, or `torch.isnan(loss).any()`) |
| `<Space>dl` | Set **logpoint** without stopping (e.g. `step={step} loss={loss.item():.4f} shape={logits.shape}`) |
| `<Space>dC` | Clear all breakpoints |
| `<F5>` / `<Space>dc` | Start debugging (opens picker including `.vscode/launch.json` targets) / Continue |
| `<F10>` / `<F11>` / `<F12>` | Step Over / Step Into / Step Out |
| `<Space>dr` / `<Space>dR` / `<Space>dx` | Run to Cursor / Restart / Terminate |

### Launch Targets (via `<F5>`)
Every `new-pytorch-project` includes `.vscode/launch.json`, so `<F5>` offers:
1. **Debug `train.py` (Apple Silicon MPS)**
2. **Debug Current File (Apple Silicon MPS)**
3. **Debug Pytest**
4. Plus built-in `nvim-dap` configs including *Step Into PyTorch Internals* (`justMyCode = false`).

### Inspecting Live Tensors & Controlling MPS Env
- `<Space>du` — toggle DAP UI (Scopes, Watches, Call Stack, Breakpoints, REPL, Console).
- `<Space>de` — evaluate an expression on the paused frame (works on MPS tensors directly):
  - `loss.item()`
  - `logits.shape, logits.dtype, logits.device`
  - `torch.isnan(logits).any().item()`
  - `torch.mps.current_allocated_memory() / 1e6`
- `<Space>dv` — toggle inline virtual text values next to variables while stepping.
- `<Space>dP` (`:DapMpsFallback`) — toggle `PYTORCH_ENABLE_MPS_FALLBACK=1` for ad-hoc DAP sessions.
- `<Space>dE` (`:DapEnv`) — set any custom env vars (e.g. `PYTORCH_MPS_HIGH_WATERMARK_RATIO=0.0`).
- **NaN / Inf gradient debugging**: add `torch.autograd.set_detect_anomaly(True)` temporarily to pinpoint the exact forward op that produced an invalid gradient during `.backward()`.

---

## 6. Unit Testing & Debugging Tests (`neotest-python`)

- `<Space>nr` — run the nearest `pytest` function under your cursor.
- `<Space>nf` — run all tests in the file.
- `<Space>nd` (or `<Space>dm`) — **debug the nearest test** under your cursor with `debugpy` (stops on any `<F9>` breakpoint).
- `<Space>ns` — toggle test summary tree · `<Space>no` — open failure output popup · `<Space>nw` — auto-rerun on save · `]n` / `[n` — jump between failures.

---

## 7. Profiling PyTorch on Apple Silicon

1. **Python `py-spy` / `cProfile`**: Press `<Space>aP` (`:PyTorchProfile`) on `train.py` (or any `.py` script).
2. **`torch.profiler`**: Type the `torchprof` snippet in Insert mode to drop in a `torch.profiler.profile(...)` block.
3. **Apple Instruments (GPU & CPU hardware timeline)**: Press `<Space>aI` (`:InstrumentsProfile`) to record a **Metal System Trace** (shows PyTorch's MPS GPU kernels on Apple Silicon) or `:InstrumentsProfile Time Profiler` and open it directly in **Instruments.app**.

---

## 8. Useful PyTorch Snippets (Insert Mode)

Type the trigger and press `<CR>` or `<Tab>`:
- `torchmps` — Apple Silicon MPS / CUDA / CPU device selector + sync
- `torchbench` — `@torch.inference_mode()` timing loop with `torch.mps.synchronize()`
- `torchprof` — `torch.profiler.profile(...)` summary table
- `nnmod` — `nn.Module` boilerplate
- `cell` — `# %%` REPL cell divider
