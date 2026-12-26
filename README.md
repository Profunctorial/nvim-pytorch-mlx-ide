# nvim-pytorch-mlx-ide

A modular, reproducible **Neovim 0.11+ IDE for PyTorch, MLX & Apple Silicon AI Inference Engineering**, forked from [`Profunctorial/nvim-cpp-cuda-ide`](https://github.com/Profunctorial/nvim-cpp-cuda-ide) (inspired by TJ DeVries' `kickstart.nvim`).

Built specifically for Apple Silicon MacBooks (M1/M2/M3/M4) to write, test, debug, validate, and profile **PyTorch (MPS)** models and **custom Apple MLX / Metal Shading Language (`.metal`) kernels** with a first-class IDE workflow.

---

## Quick Install (macOS Apple Silicon)

```bash
cd ~/Documents/GitHub/nvim-pytorch-mlx-ide
./install.sh
```

`install.sh` automatically:
1. Installs CLI tools via Homebrew (`neovim`, `ripgrep`, `fd`, `tree-sitter-cli`, `cmake`, `ninja`, `clang-format`, `ruff`, `basedpyright`, `bear`, `taplo`, `uv`).
2. Symlinks `nvim/` → `~/.config/nvim`, `config/clangd/metal_shim/` → `~/.config/clangd/metal_shim`, `config/.clang-format` → `~/.clang-format`, `config/.clang-tidy` → `~/.clang-tidy`, `scripts/new-pytorch-project` → `~/.local/bin/new-pytorch-project`, and `scripts/new-mlx-project` → `~/.local/bin/new-mlx-project`.
3. Auto-detects your macOS SDK (`xcrun --show-sdk-path`) and renders `~/.config/clangd/config.yaml` with the verified **Metal Shading Language clangd compatibility shim** (zero false errors on `.metal` files!).
4. Optionally installs JetBrainsMono Nerd Font (`--skip-font` to skip).
5. Headlessly syncs `lazy.nvim` plugins, Treesitter grammars (`python`, `cpp`, `llvm`, `objc`, `toml`, ...), and Mason tools (`basedpyright`, `ruff`, `debugpy`, `codelldb`, `lua-language-server`, `neocmakelsp`, `stylua`, `taplo`).

---

## What's Included

### Repository Layout
```text
.
├── install.sh                               # One-command macOS Apple Silicon installer
├── KEYBINDINGS.md                           # Complete keybinding & custom command reference
├── PYTORCH.md                               # Pure PyTorch Apple Silicon (MPS) workflow, debugging & profiling guide
├── scripts/
│   ├── new-pytorch-project                  # CLI scaffolder for pure PyTorch Apple Silicon (MPS) projects
│   └── new-mlx-project                      # CLI scaffolder for PyTorch + MLX custom Metal kernel projects
├── templates/
│   ├── pytorch-mps-project/                 # Pure PyTorch (MPS) template: Transformer, training, bench, profiler, DAP launch.json
│   └── mlx-kernel-project/                  # Ready-to-run uv + MLX + PyTorch + .metal kernel template
├── config/
│   ├── .clang-format                        # LLVM-based Metal/C++ format style
│   ├── .clang-tidy                          # C++ clang-tidy defaults
│   └── clangd/
│       ├── config.yaml.template             # Configures clangd for .metal + C++20/ObjC++ on macOS
│       └── metal_shim/                      # MSL 3.x shim headers for 0-error clangd completion/hover
└── nvim/
    ├── init.lua                             # Core options, .metal/.ll filetypes, Python/Metal errorformat, Telescope, Treesitter, Which-Key
    ├── after/queries/python/injections.scm  # Treesitter Metal syntax highlighting inside mx.fast.metal_kernel(...) strings!
    ├── colors/
    │   ├── silicon.lua                      # Default Apple Silicon / PyTorch / MLX dark theme
    │   └── nvidia.lua                       # Preserved NVIDIA theme (:colorscheme nvidia)
    └── lua/custom/
        ├── env.lua                          # Shared .venv / VIRTUAL_ENV / conda / uv Python resolver
        ├── snippets/pytorch_mlx.lua         # PyTorch, MLX & Metal kernel LuaSnip snippets
        └── plugins/
            ├── ide.lua                      # neo-tree, bufferline, lualine (with live .venv badge), dropbar, trouble, overseer, grug-far, diffview, neogit, flash, neogen, ufo
            ├── lsp.lua                      # basedpyright, ruff, venv-selector, Apple clangd (Metal/C++/ObjC++), taplo, blink.cmp, conform, cmake-tools
            ├── repl.lua                     # iron.nvim interactive Python/IPython REPL with `# %%` code cells
            ├── debug.lua                    # nvim-dap + dap-ui + virtual-text + dap-python (debugpy) + codelldb + Metal/MPS debug env toggles
            ├── test.lua                     # neotest + neotest-python (pytest) + neotest-gtest
            └── analysis.lua                 # Live xcrun metal lint, Godbolt AIR LLVM IR viewer, metallib objdump, Metal shader validation, Xcode GPU capture (.gputrace), Instruments, ARM64 ASM
```

### Key PyTorch, MLX & Metal Kernel Capabilities
- **Python / PyTorch / MLX LSP & Formatting**:
  - **`basedpyright`** (modern PyTorch/MLX type inference + inlay hints + auto-imports) paired with **`ruff`** LSP + **`conform.nvim`** (`ruff_organize_imports` + `ruff_format` on save).
  - **`venv-selector.nvim`** (`<leader>vs`) to switch between `uv` `.venv`, conda, and pyenv — automatically syncing `basedpyright`, `debugpy`, `neotest-python`, `iron.nvim`, and the `lualine` status badge.
- **First-Class Custom Metal & MLX Kernel Authoring**:
  - **Dual-engine `.metal` intelligence**: Apple `clangd` 21 (using our verified MSL 3.x shim for 0-error autocomplete, hover, inlay hints, and SIMD-group / `simdgroup_float8x8` types) + **live Apple `xcrun metal` compiler diagnostics** (`nvim-lint`) on open/save!
  - **Inline Metal-in-Python syntax highlighting**: Treesitter injection (`after/queries/python/injections.scm`) highlights MSL strings inside `mx.fast.metal_kernel(source="""...""")`, `header="""..."""`, `metal_source = """..."""`, or strings preceded by `# metal`.
  - **Godbolt-style Metal AIR LLVM IR Viewer (`<leader>aA` / `:MetalViewAir`)**: Compiles `.metal` with `xcrun metal -O2 -gline-tables-only -S -emit-llvm` and links every AIR IR instruction bidirectionally to its `.metal` source line via `!dbg` / `!DILocation` metadata.
  - **Metal GPU Sanitizer & Xcode GPU Frame Capture**: Run your MLX/PyTorch kernel under `MTL_DEBUG_LAYER=1 MTL_SHADER_VALIDATION=1` (`<leader>aV`), `MLX_METAL_DEBUG=1` (`<leader>aK`), or capture and open `.gputrace` directly in Xcode's Metal Debugger (`<leader>aG`).
  - **Apple Instruments Integration (`<leader>aI`)**: One-keystroke `xcrun xctrace` recording with `"Metal System Trace"` or `"Time Profiler"`.
- **Interactive `# %%` REPL (`iron.nvim`)**: Send code cells (`<leader>rc`), visual selections (`<leader>rv`), or files (`<leader>rf`) to your project's IPython/Python REPL without leaving Neovim.
- **Debugging & Unit Testing**:
  - `nvim-dap-python` (`debugpy`) + `codelldb` + `nvim-dap-virtual-text` + persistent breakpoints (`<F5>`, `<F9>`, `<leader>dM` to toggle Metal validation env vars).
  - `neotest` with `pytest` (`neotest-python`) & `GoogleTest` (`neotest-gtest`) — run (`<leader>nr`) or debug (`<leader>nd`) the test under your cursor.

---

## Starter Project Templates

### 1. Pure PyTorch (Apple Silicon MPS — no MLX or `.metal`)

Scaffold a standalone PyTorch project accelerated by Apple Silicon's GPU (`torch.device("mps")`), with pre-wired `nvim-dap` / `.vscode/launch.json` debugging, `pytest`, `torch.profiler`, and MPS benchmarks (see **[PYTORCH.md](./PYTORCH.md)** for full docs):

```bash
new-pytorch-project my_pytorch_app --sync
cd my_pytorch_app
make test        # Verify MPS availability, MPS vs CPU parity & gradients
make train       # Run bf16 MPS training loop
make bench       # Benchmark MPS vs CPU latency & tok/s
make profile     # Run torch.profiler & export Perfetto JSON trace
nvim src/my_pytorch_app/model.py
```

### 2. Custom MLX / Metal Kernel Project

Scaffold a custom Metal kernel + MLX project (with PyTorch MPS cross-checking):

```bash
new-mlx-project my_kernel --sync
cd my_kernel
make test        # Verify custom SIMD RMSNorm & fused SwiGLU vs MLX & PyTorch MPS
make bench       # Measure median latency & GB/s memory bandwidth
make validate    # Run with Apple Metal Debug Layer & Shader Validation
nvim src/my_kernel/kernels.py
```

---

## Keybinding Quick Reference (`<leader>` = `Space`)

> See **[KEYBINDINGS.md](./KEYBINDINGS.md)** for the full reference.

| Category | Keymap | Action |
|---|---|---|
| **Python / Venv / REPL** | `<leader>vs` / `<leader>vc` | Select Python VirtualEnv (`uv` / `.venv` / conda) / Cached Venv |
| | `<leader>rr` / `<leader>rR` | Toggle IPython/Python REPL / Restart REPL (reload `.metal` edits) |
| | `<leader>rc` / `<leader>rn` / `<leader>rv` | Send `# %%` Cell / Send Cell & Next / Send Visual Selection |
| **Metal & MLX Kernels** | `<leader>am` / `<leader>aA` / `<leader>aM` | `xcrun metal` Check / **Metal AIR LLVM IR (line sync)** / `.metallib` Info |
| | `<leader>ak` / `<leader>aV` / `<leader>aK` | Run MLX Script / **Metal Shader Validation** / `MLX_METAL_DEBUG=1` |
| | `<leader>aG` / `<leader>aI` / `<leader>aP` | **Xcode GPU Capture (`.gputrace`)** / **Instruments** / Python Profile |
| | `<leader>ar` / `<leader>ap` / `<leader>aS` | Project `ruff check` / `basedpyright` / **Apple Silicon ARM64 ASM** |
| **Run, Build & Tests** | `<F7>` / `<leader>bP` / `<leader>bm` | **Smart Action** (MetalCheck / Python / Make / CMake) / Run Python / Make |
| | `<leader>nr` / `<leader>nf` / `<leader>nd` / `<leader>ns` | **Neotest**: Run Nearest / Run File / Debug Test / Summary Tree |
| **Debugging** | `<F5>` / `<F10>` / `<F11>` / `<F12>` / `<F9>` | Start/Continue / Step Over / Into / Out / Persistent Breakpoint |
| | `<leader>du` / `<leader>de` / `<leader>dP` / `<leader>dM` / `<leader>dE` | DAP UI / Eval Tensor Expr / Toggle MPS Fallback / Toggle Metal Validation / Custom Env |
| **Search & Navigation** | `<leader>sf` / `<leader>sg` / `<leader>sR` / `\` | Find Files / Live Grep / Workspace Search & Replace / File Explorer |
| | `gd` / `gr` / `K` / `gra` / `grn` / `<leader>cD` | Definition / References / Hover / Code Action / Rename / Docstring |
