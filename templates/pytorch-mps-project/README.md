# __PROJECT_NAME__

Pure **PyTorch Apple Silicon (MPS)** project scaffolded by `new-pytorch-project` — no MLX or custom `.metal` shaders required. Uses PyTorch's native Apple Silicon Metal Performance Shaders (`torch.device("mps")`) backend for GPU-accelerated training, inference, debugging, and profiling.

## Quick Start

```bash
uv sync                # Create .venv with PyTorch, NumPy, pytest, IPython, ruff, basedpyright
make test              # Run pytest (MPS availability, MPS vs CPU parity, backprop gradients)
make train             # Run sample MPS training loop with bf16 autocast
make bench             # Benchmark MPS vs CPU inference latency & tok/s
make profile           # Run torch.profiler op breakdown + export Perfetto JSON trace
make debug-anomaly     # Run training with torch.autograd.set_detect_anomaly(True)
make lint              # Ruff lint check
make typecheck         # basedpyright static type check
```

## Project Structure

```text
.
├── Makefile
├── pyproject.toml                   # Pure PyTorch + dev tooling (ruff, basedpyright, pytest, ipython)
├── .vscode/launch.json              # Pre-wired Neovim DAP (debugpy) & VS Code debug configs
├── src/__PROJECT_NAME__/
│   ├── device.py                    # Apple Silicon MPS selection, synchronize, autocast & memory stats
│   └── model.py                     # Pre-RMSNorm SwiGLU Transformer using MPS-accelerated PyTorch SDPA
├── scripts/
│   ├── train.py                     # MPS training loop (AdamW, cosine LR, grad clip, --detect-anomaly)
│   └── bench_mps.py                 # MPS vs CPU latency/tok-s benchmark + torch.profiler trace exporter
└── tests/
    └── test_model.py                # Pytest suite (MPS parity vs CPU, fp32/fp16/bf16, gradients)
```

---

## Neovim IDE & Debugging Workflow

Open the project in Neovim:

```bash
nvim src/__PROJECT_NAME__/model.py
```

### 1. Navigating Files & Code Outline
- `<Space>e` or `\` — toggle the left **File Explorer** (`neo-tree`).
- `<Space>cs` — toggle the right **Document Outline** (`trouble` symbols: classes, methods, globals).
- `gO` — fuzzy-jump to any symbol in the current file; `<Space>sf` / `<Space>sg` — find files / live grep.
- `<Space>vs` — switch Python `.venv` (usually auto-detected from `.venv/`).

### 2. Running & Interactive `# %%` REPL
- `<F7>` or `<Space>bP` — run the currently open Python file via `.venv` in the Overseer panel.
- `<Space>rr` — open an interactive IPython REPL side split (using `.venv`).
- `<Space>rc` / `<Space>rn` — send the current `# %%` cell to the REPL (`<Space>rv` sends a visual selection, `<Space>rR` restarts).

### 3. Debugging PyTorch & MPS Tensors (`nvim-dap` + `debugpy`)
This template ships with [`.vscode/launch.json`](./.vscode/launch.json), which `nvim-dap` picks up automatically when you press `<F5>`.

1. **Set breakpoints**:
   - `<F9>` (`<Space>db`) — persistent breakpoint (survives restarting Neovim).
   - `<Space>dB` — **conditional breakpoint** (e.g. `step == 5` or `torch.isnan(loss).any()`).
   - `<Space>dl` — **logpoint** without pausing (e.g. `step={step} loss={loss.item():.4f} shape={logits.shape}`).
2. **Start debugging**:
   - Press `<F5>` and select one of the preconfigured MPS launch targets:
     - *PyTorch MPS: Debug Training Loop (`scripts/train.py`)*
     - *PyTorch MPS: Debug Training Loop (Autograd Anomaly Detection)*
     - *PyTorch MPS: Debug Benchmark (`scripts/bench_mps.py`)*
     - *PyTorch MPS: Debug Current File*
     - *PyTorch MPS: Debug Pytest Suite*
   - Or place your cursor on any test in `tests/test_model.py` and press `<Space>nd` (or `<Space>dm`) to debug **just that test**.
3. **Step & inspect live MPS tensors**:
   - `<F10>` Step Over · `<F11>` Step Into · `<F12>` Step Out · `<Space>dr` Run to Cursor · `<Space>dx` Stop.
   - `<Space>du` — toggle DAP UI (Scopes, Watches, Call Stack, Breakpoints, REPL, Console).
   - `<Space>de` — evaluate any expression on a paused frame (e.g., `loss.item()`, `logits.shape`, `logits.device`, `torch.mps.current_allocated_memory() / 1e6`, `x.isnan().any()`).
   - `<Space>dP` (`:DapMpsFallback`) — toggle `PYTORCH_ENABLE_MPS_FALLBACK=1` for ad-hoc launch configs.
   - `<Space>dE` (`:DapEnv`) — set any custom env vars (e.g. `PYTORCH_MPS_HIGH_WATERMARK_RATIO=0.0`).

### 4. Testing (`neotest-python`)
- `<Space>nr` — run the nearest `pytest` function under your cursor.
- `<Space>nf` — run all tests in the current file.
- `<Space>nd` — debug the nearest `pytest` function with `debugpy`.
- `<Space>ns` — toggle test summary tree · `<Space>no` — open failure output · `]n` / `[n` — jump between failed tests.

### 5. Profiling Apple Silicon MPS Performance
- **PyTorch Op Profiler**: Run `make profile` — prints top ops by CPU time and writes `traces/pytorch_mps_profile.json` (open in [ui.perfetto.dev](https://ui.perfetto.dev) or `chrome://tracing`).
- **Python Flamegraph / cProfile**: Press `<Space>aP` (`:PyTorchProfile`) on any `.py` script.
- **Apple Instruments GPU Timeline**: Press `<Space>aI` (`:InstrumentsProfile`) on `scripts/bench_mps.py` or `scripts/train.py` to record a **Metal System Trace** (shows PyTorch's MPS GPU kernels on Apple Silicon) or `:InstrumentsProfile Time Profiler` and open directly in **Instruments.app**.

### 6. Apple Silicon MPS Tips
- **Always call `torch.mps.synchronize()` before stopping a timer** (handled by `sync_device(device)` in `device.py`), because MPS dispatches GPU kernels asynchronously.
- **Unsupported MPS ops**: Keep `PYTORCH_ENABLE_MPS_FALLBACK=1` set (already enabled in `Makefile` and `.vscode/launch.json`) so rare ops missing an MPS kernel automatically fall back to CPU instead of raising `NotImplementedError`.
- **Unified memory**: `torch.mps.current_allocated_memory()` tracks PyTorch tensor allocations; `torch.mps.empty_cache()` frees cached blocks back to macOS.
