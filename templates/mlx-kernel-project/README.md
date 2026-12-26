# __PROJECT_NAME__

Starter **MLX Custom Metal Kernel + PyTorch Apple Silicon** project scaffolded by `new-mlx-project`.

## Quick Start

```bash
uv sync
make test          # Correctness vs MLX & PyTorch MPS (float32 / float16 / bfloat16)
make bench         # Median latency & GB/s memory bandwidth
make validate      # Run with Apple Metal Debug Layer & Shader Validation
make capture       # Capture .gputrace for Xcode Metal GPU Debugger
```

## Neovim Workflow

- Open `src/__PROJECT_NAME__/kernels.py`:
  - Inline `mx.fast.metal_kernel(source="""...""")` gets C++/Metal syntax highlighting automatically.
  - Press `<leader>vs` to select `.venv` (usually auto-detected!).
  - Press `<F7>` or `<leader>ak` to run the benchmark, `<leader>aV` for Metal shader validation, `<leader>rr` / `<leader>rc` for `# %%` REPL cells.
- Open `kernels/row_softmax.metal`:
  - Full `clangd` completion, hover, and live Apple `xcrun metal` compiler diagnostics on save.
  - Press `<leader>am` (`:MetalCheck`), `<leader>aA` (`:MetalViewAir` Godbolt-style AIR IR viewer), `<leader>aM` (`:MetalMetallibInfo`).
- Open `tests/test_kernels.py`:
  - Press `<leader>nr` to run the nearest pytest case, `<leader>nd` to debug it with `debugpy`.
- Open `scripts/profile_capture.py`:
  - Press `<leader>aG` (`:MlxMetalCapture`) to capture and open `.gputrace` in Xcode.
