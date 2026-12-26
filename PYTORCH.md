# Pure PyTorch on Apple Silicon (MPS) Guide

This guide covers the **pure PyTorch** workflow in `nvim-pytorch-mlx-ide` — using Apple Silicon's GPU via PyTorch's native **MPS (Metal Performance Shaders)** backend, with **no MLX and no custom `.metal` shaders**.

---

## 1. Create a Pure PyTorch MPS Project

```bash
new-pytorch-project ~/Documents/GitHub/my_pytorch_app --sync
cd ~/Documents/GitHub/my_pytorch_app
make test     # Verify Apple Silicon MPS, MPS-vs-CPU parity & gradients
make train    # Run bf16 MPS training loop
make bench    # Compare MPS vs CPU latency & throughput
nvim src/my_pytorch_app/model.py
```

`new-pytorch-project` scaffolds:
- `pyproject.toml` — `torch` + `numpy` plus dev tools (`pytest`, `ipython`, `ruff`, `basedpyright`), managed by `uv`
- `.vscode/launch.json` — preconfigured Neovim DAP (`debugpy`) & VS Code debug targets with `PYTORCH_ENABLE_MPS_FALLBACK=1`
- `src/<pkg>/device.py` — `get_device()`, `sync_device()`, `empty_cache()`, `memory_stats_mb()`, `autocast_ctx()`
- `src/<pkg>/model.py` — MPS-accelerated pre-RMSNorm SwiGLU Transformer using `F.scaled_dot_product_attention` + `# %%` REPL cells
- `scripts/train.py` — Apple Silicon MPS training loop (`AdamW`, cosine LR, grad clipping, `--detect-anomaly`)
- `scripts/bench_mps.py` — MPS vs CPU benchmark + `--profile` (`torch.profiler` + Perfetto JSON export)
- `tests/test_model.py` — parametrized `pytest` suite (`fp32`/`fp16`/`bf16`, MPS vs CPU parity, gradient health)
- `Makefile` — `setup`, `test`, `train`, `bench`, `profile`, `debug-anomaly`, `lint`, `format`, `typecheck`

---

## 2. Apple Silicon GPU Acceleration (MPS) Essentials

| Pattern | Why It Matters on Apple Silicon |
|---|---|
| `device = get_device()` | Picks `torch.device("mps")` automatically when available |
| `PYTORCH_ENABLE_MPS_FALLBACK=1` | Falls back to CPU automatically for rare ops lacking an MPS kernel instead of crashing |
| `torch.mps.synchronize()` (`sync_device`) | Required before stopping timers — MPS dispatches GPU kernels asynchronously |
| `torch.autocast("mps", dtype=torch.bfloat16)` | Accelerates matmuls & SDPA on M-series GPUs with better range than `float16` |
| `torch.mps.current_allocated_memory()` | Tracks live PyTorch tensor memory in unified RAM (`torch.mps.empty_cache()` releases cached blocks) |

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

- **Run current file**: `<F7>` or `<Space>bP` runs the open `.py` file via `.venv` in Overseer (or `<Space>bm` / `<Space>bM` to pick `Makefile` targets like `train`, `bench`, `profile`).
- **Interactive IPython REPL (`iron.nvim`)**:
  - `<Space>rr` — toggle IPython REPL split using your `.venv`.
  - `<Space>rc` — send the current `# %%` cell (try it in `model.py`).
  - `<Space>rn` — send cell and jump to the next cell.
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
1. **PyTorch MPS: Debug Training Loop (`scripts/train.py`)**
2. **PyTorch MPS: Debug Training Loop (Autograd Anomaly Detection)** (`--detect-anomaly`)
3. **PyTorch MPS: Debug Benchmark (`scripts/bench_mps.py`)**
4. **PyTorch MPS: Debug Current File** (with `PYTORCH_ENABLE_MPS_FALLBACK=1`)
5. **PyTorch MPS: Debug Pytest Suite**
6. Plus built-in `nvim-dap` configs including *Step Into PyTorch Internals* (`justMyCode = false`).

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
- **NaN / Inf gradient debugging**: run `make debug-anomaly` or pick the *Autograd Anomaly Detection* launch config in `<F5>` — PyTorch will pinpoint the exact forward op that produced an invalid gradient during `.backward()`.

---

## 6. Unit Testing & Debugging Tests (`neotest-python`)

Open `tests/test_model.py`:
- `<Space>nr` — run the nearest `pytest` function under your cursor.
- `<Space>nf` — run all tests in the file.
- `<Space>nd` (or `<Space>dm`) — **debug the nearest test** under your cursor with `debugpy` (stops on any `<F9>` breakpoint inside the test or inside `src/`!).
- `<Space>ns` — toggle test summary tree · `<Space>no` — open failure output popup · `<Space>nw` — auto-rerun on save · `]n` / `[n` — jump between failures.

---

## 7. Profiling PyTorch on Apple Silicon

1. **`torch.profiler` + Perfetto timeline**:
   - Run `make profile` (or `uv run python scripts/bench_mps.py --profile`).
   - Prints top ops sorted by CPU time and writes `traces/pytorch_mps_profile.json` (load in [ui.perfetto.dev](https://ui.perfetto.dev)).
2. **Python `py-spy` / `cProfile`**:
   - Open `scripts/train.py` or `scripts/bench_mps.py` and press `<Space>aP` (`:PyTorchProfile`).
3. **Apple Instruments (GPU & CPU hardware timeline)**:
   - Press `<Space>aI` (`:InstrumentsProfile`) to record a **Metal System Trace** (shows PyTorch's MPS GPU kernels executing on Apple Silicon) or `:InstrumentsProfile Time Profiler` and open it directly in **Instruments.app**.

---

## 8. Useful PyTorch Snippets (Insert Mode)

Type the trigger and press `<CR>` or `<Tab>`:
- `torchmps` — Apple Silicon MPS / CUDA / CPU device selector + `sync_device`
- `torchbench` — `@torch.inference_mode()` timing loop with `torch.mps.synchronize()`
- `torchprof` — `torch.profiler.profile(...)` summary table
- `nnmod` — `nn.Module` boilerplate
- `cell` — `# %%` REPL cell divider
