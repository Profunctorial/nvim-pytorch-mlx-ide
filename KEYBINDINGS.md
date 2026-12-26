# Keybindings & Custom Commands Reference (PyTorch / MLX / Metal IDE)

**Leader key:** `<Space>` (both `<leader>` and `<localleader>`).  
Press `<Space>` and pause briefly to browse groups via **which-key**, or `<leader>sk` to fuzzy-search every keybinding.

---

## Python VirtualEnv & Interactive `# %%` REPL (`venv-selector` + `iron.nvim`)

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>vs` | `:VenvSelect` | Pick Python virtual environment (`uv` `.venv`, conda, pyenv, poetry) |
| `n` | `<leader>vc` | `:VenvSelectCached` | Restore last selected virtual environment |
| `n` | `<leader>rr` | `:IronRepl` | Toggle Python / IPython REPL vertical split |
| `n` | `<leader>rR` | `:IronRestart` | Restart REPL (clean reload after editing `.metal` files) |
| `n` | `<leader>rc` | — | Send current `# %%` code cell to REPL |
| `n` | `<leader>rn` | — | Send current `# %%` code cell and move cursor to next cell |
| `n` | `<leader>rl` | — | Send current line to REPL |
| `v` | `<leader>rv` | — | Send visual selection to REPL |
| `n` | `<leader>rf` | — | Send entire file to REPL |
| `n` | `<leader>rk` | — | Interrupt (`Ctrl-C`) running cell in REPL |
| `n` | `<leader>rC` | — | Clear REPL screen |
| `n` | `<leader>rq` | — | Quit REPL |

---

## Apple Metal, MLX & PyTorch Kernel Engineering (`<leader>a*`)

| Mode | Keymap | Command | Action |
|---|---|---|---|
| `n` | `<leader>am` | `:MetalCheck [std]` | Compile-check `.metal` with Apple `xcrun metal -Wall -Wextra` → Trouble |
| `n` | `<leader>aA` | `:MetalViewAir [std]` | Compile `.metal` to **Apple AIR LLVM IR (`-O2`)** with Godbolt bidirectional `!dbg` line sync (`<CR>`/`gd` jumps to source) |
| `n` | `<leader>aM` | `:MetalMetallibInfo [std]` | Build `.air` → `.metallib` and inspect via `xcrun metal-objdump` |
| `n` | `<leader>ak` | `:MlxRunKernel` | Run current MLX / PyTorch `.py` script in bottom terminal split |
| `n` | `<leader>aV` | `:MlxValidate` | Run with `MTL_DEBUG_LAYER=1 MTL_SHADER_VALIDATION=1` (Apple GPU memory/bounds sanitizer) |
| `n` | `<leader>aK` | `:MlxDebugMetal` | Run with `MLX_METAL_DEBUG=1` (MLX Metal compilation & dispatch diagnostics) |
| `n` | `<leader>aG` | `:MlxMetalCapture` | Run with `MTL_CAPTURE_ENABLED=1` and auto-open generated `.gputrace` in **Xcode GPU Debugger** |
| `n` | `<leader>aI` | `:InstrumentsProfile [tpl]` | Record macOS `xctrace` (`Metal System Trace` / `Time Profiler`) & open in **Instruments.app** |
| `n` | `<leader>aP` | `:PyTorchProfile` | Profile Python script via `py-spy` (flamegraph) or `cProfile -s cumtime` |
| `n` | `<leader>ar` | `:RuffCheckProject` | Workspace-wide `ruff check` → Trouble / Quickfix |
| `n` | `<leader>ap` | `:BasedPyrightCheck` | Workspace-wide `basedpyright` typecheck → Trouble / Quickfix |
| `n` | `<leader>aS` | `:HostViewAsm [-O3]` | Compile C/C++/ObjC++ to **Apple Silicon ARM64 assembly** (`-mcpu=native`) w/ `.loc` sync |
| `n` | `<leader>at` | `:ClangTidyFile` | Standalone `clang-tidy` on current C/C++ file |
| `n` | `<leader>as` | `:ClangStaticAnalyze` | Clang Static Analyzer on current C/C++ file |
| `n` | `<leader>ab` | `:BearGenerate [cmd]` | Generate `compile_commands.json` via `bear` |

---

## LSP, Formatting & Code Intelligence (`basedpyright` + `ruff` + `clangd` + `conform`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `gd` / `gr` / `gI` / `gD` / `<leader>D` | Definition / References / Implementation / Declaration / Type Definition |
| `n` | `K` / `gra` / `grn` | Hover Docs / Code Action (Ruff quickfixes, imports, clangd fix-its) / Rename |
| `n` | `<leader>cI` / `<leader>cO` | Incoming / Outgoing Call Hierarchy |
| `n` | `<leader>cD` | Generate Google-style Python docstring or Doxygen comment (`neogen`) |
| `n` | `<leader>ch` or `<A-o>` | Switch Header / Source (`.h`/`.hpp` ↔ `.metal`/`.mm`/`.cpp`) |
| `n` | `<leader>cA` / `<leader>ci` / `<leader>ct` | Clang AST / Symbol Info / Type Hierarchy (on `.metal` / C++ files) |
| `n` / `v` | `<leader>f` | Format buffer (`ruff_organize_imports` + `ruff_format` / `clang-format` / `taplo` / `stylua`) |

---

## Build, Run & Unit Testing (`overseer` + `neotest-python` + `neotest-gtest`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<F7>` | **Smart Action** — `:MetalCheck` on `.metal`, `:RunPythonFile` on `.py`, else `make` / CMake |
| `n` | `<leader>bP` / `<leader>bm` / `<leader>bM` | Run current Python file / Run `make` / Pick Makefile or `.vscode/tasks.json` task |
| `n` | `<leader>ba` / `<leader>bw` / `<leader>bo` | Re-run last task / Watch & auto-re-run on save / Toggle Overseer panel |
| `n` | `<leader>nr` / `<leader>nf` | Run nearest `pytest` (or GTest) under cursor / Run all tests in file |
| `n` | `<leader>nd` | **Debug nearest test under cursor** (`debugpy` for Python, `codelldb` for C++) |
| `n` | `<leader>ns` / `<leader>no` / `<leader>nw` | Toggle test summary tree / Open output popup / Watch file on save |
| `n` | `]n` / `[n` | Jump to next / previous failed test |

---

## Debugging (`nvim-dap` + `dap-python` + `codelldb` + `dap-ui`)

| Mode | Keymap | Action |
|---|---|---|
| `n` | `<F5>` / `<F10>` / `<F11>` / `<F12>` | Start/Continue / Step Over / Step Into / Step Out |
| `n` | `<F9>` / `<leader>dB` / `<leader>dl` / `<leader>dC` | Persistent Breakpoint / Conditional / Logpoint / Clear All |
| `n` | `<leader>du` / `<leader>dv` / `<leader>de` / `<leader>dp` | Toggle DAP UI / Virtual Text / Eval Expression (inspect tensors) / Hover |
| `n` | `<leader>dm` / `<leader>dK` | Debug nearest `pytest` method / class (`dap-python`) |
| `n` | `<leader>dP` / `<leader>dM` / `<leader>dE` / `<leader>dD` | Toggle PyTorch MPS Fallback (`:DapMpsFallback`) / Toggle Metal Validation & MLX Debug / Custom DAP Env / Disassembly View |
| `n` | `<leader>dJ` / `<leader>dr` / `<leader>dR` / `<leader>dx` | Load `.vscode/launch.json` / Run to Cursor / Restart / Terminate |

---

## PyTorch, MLX & Metal Snippets (`LuaSnip`)

Type trigger in Insert mode and press `<CR>` or `<Tab>`:

| Filetype | Trigger | Expands To |
|---|---|---|
| Python | `mlxkernel` | `mx.fast.metal_kernel(...)` inline custom kernel + wrapper function |
| Python | `mlxload` | Helper loading standalone `.metal` file into `mx.fast.metal_kernel` |
| Python | `mlxbench` | MLX GPU latency + GB/s bandwidth benchmark (`mx.eval` + `mx.synchronize`) |
| Python | `mlxcapture` | `mx.metal.start_capture` / `stop_capture` `.gputrace` block |
| Python | `torchmps` | Apple Silicon MPS / CUDA / CPU device selector + sync helper |
| Python | `torchbench` | `@torch.inference_mode()` benchmark with `torch.mps.synchronize()` |
| Python | `torchprof` | `torch.profiler.profile(...)` table summary |
| Python | `nnmod` / `mlxmod` | PyTorch `nn.Module` / MLX `mlx.nn.Module` boilerplate |
| Python | `pytestmlx` | Parametrized `pytest` accuracy check across `float32`/`float16`/`bfloat16` |
| Python | `cell` | `# %%` REPL code cell delimiter |
| Metal | `mkernel` | Standalone `kernel void` with `[[buffer(n)]]` + `[[thread_position_in_grid]]` |
| Metal | `msimd` | Apple Silicon 32-wide `simd_sum` + `threadgroup` shared-memory reduction |
| Metal | `mmma` | `simdgroup_float8x8` hardware matrix multiply-accumulate |
| Metal | `mbarrier` | `threadgroup_barrier(mem_flags::mem_threadgroup)` |
| Metal | `mlxbody` | `// mlx:body` kernel body fragment for `mx.fast.metal_kernel` |

---

## Core Editing, Search, Git & Toggles

| Mode | Keymap | Action |
|---|---|---|
| `n` | `\` / `<leader>e` / `<C-\>` / `<leader>tt` | File Explorer (`neo-tree`) / Bottom Terminal / Floating Terminal |
| `n` | `<leader>cs` / `<leader>cl` / `gO` / `gW` / `<leader>;` | Document Outline (`trouble`) / LSP Panel / Fuzzy File Symbols / Workspace Symbols / Breadcrumbs (`dropbar`) |
| `n` | `<leader>sf` / `<leader>sg` / `<leader>sw` / `<leader><leader>` | Find Files / Live Grep / Grep Word / Open Buffers |
| `n` | `<leader>sR` / `<leader>sW` | Workspace Search & Replace (`grug-far`) |
| `n` | `<leader>xx` / `<leader>xX` / `<leader>xQ` | Workspace Diagnostics / Buffer Diagnostics / Quickfix (`trouble`) |
| `n` | `<leader>gg` / `<leader>gd` / `<leader>gh` | Neogit / Diffview / File Git History |
| `n` | `s` / `S` / `af`/`if` / `ac`/`ic` / `za` / `zK` | Flash Jump / Treesitter Select / Function & Class Textobjects / Fold / Peek |
| `n` | `<leader>th` / `<leader>tf` / `<leader>td` / `<leader>tl` / `<leader>tc` | Toggle Inlay Hints / Format-on-Save / Diagnostic Lines / Auto Metal Lint / Sticky Context |
