#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKIP_BREW=false
SKIP_SYNC=false
SKIP_FONT=false
USE_COPY=false

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Install and reproduce the macOS Apple Silicon PyTorch, MLX & Metal Neovim IDE
(basedpyright, ruff, venv-selector, iron.nvim REPL, debugpy/codelldb DAP,
neotest pytest/gtest, Apple clangd Metal shim, live xcrun metal lint, AIR IR viewer).

Options:
  --skip-brew   Skip Homebrew package installation
  --skip-sync   Skip headless Lazy plugin, Treesitter & Mason sync
  --skip-font   Skip installing JetBrainsMono Nerd Font
  --copy        Copy config files instead of symlinking them to this repo
  -h, --help    Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-brew) SKIP_BREW=true; shift ;;
    --skip-sync) SKIP_SYNC=true; shift ;;
    --skip-font) SKIP_FONT=true; shift ;;
    --copy) USE_COPY=true; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

log()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }

# 1. Install macOS CLI toolchain via Homebrew
if [[ "$SKIP_BREW" == false ]]; then
  if command -v brew >/dev/null 2>&1; then
    log "Installing Neovim, Python ML & Metal tooling via Homebrew..."
    HOMEBREW_NO_AUTO_UPDATE=1 brew install \
      neovim \
      ripgrep \
      fd \
      tree-sitter-cli \
      cmake \
      ninja \
      clang-format \
      ruff \
      basedpyright \
      bear \
      taplo \
      uv || warn "Some Homebrew packages may already be installed or unavailable."
  else
    warn "Homebrew not found; install neovim, ripgrep, fd, tree-sitter-cli, ruff, basedpyright, clang-format, uv manually."
  fi
fi

# Verify Xcode / Metal Toolchain availability
if command -v xcrun >/dev/null 2>&1 && xcrun --find metal >/dev/null 2>&1; then
  log "Detected Apple Metal compiler: $(xcrun --find metal)"
else
  warn "Apple Metal compiler not found via 'xcrun --find metal'. Install Xcode or run: xcodebuild -downloadComponent MetalToolchain"
fi

# 2. Backup & symlink (or copy) config targets
resolve_link() {
  python3 -c 'import os, sys; print(os.path.realpath(sys.argv[1]))' "$1" 2>/dev/null || true
}

install_target() {
  local src="$1"
  local dst="$2"
  mkdir -p "$(dirname "$dst")"

  if [[ -L "$dst" ]]; then
    local current
    current="$(resolve_link "$dst")"
    local expected
    expected="$(resolve_link "$src")"
    if [[ "$current" == "$expected" ]]; then
      log "Already linked: $dst -> $src"
      return
    fi
    rm -f "$dst"
  elif [[ -e "$dst" ]]; then
    local backup="${dst}.bak.$(date +%Y%m%d%H%M%S)"
    warn "Backing up existing $dst -> $backup"
    mv "$dst" "$backup"
  fi

  if [[ "$USE_COPY" == true ]]; then
    cp -R "$src" "$dst"
    log "Copied $src -> $dst"
  else
    ln -s "$src" "$dst"
    log "Linked $dst -> $src"
  fi
}

mkdir -p "$HOME/.local/bin" "$HOME/.config/clangd"

install_target "$REPO_DIR/nvim" "$HOME/.config/nvim"
install_target "$REPO_DIR/config/.clang-tidy" "$HOME/.clang-tidy"
install_target "$REPO_DIR/config/.clang-format" "$HOME/.clang-format"
install_target "$REPO_DIR/config/clangd/metal_shim" "$HOME/.config/clangd/metal_shim"
chmod +x "$REPO_DIR/scripts/new-mlx-project" "$REPO_DIR/scripts/new-pytorch-project"
install_target "$REPO_DIR/scripts/new-mlx-project" "$HOME/.local/bin/new-mlx-project"
install_target "$REPO_DIR/scripts/new-pytorch-project" "$HOME/.local/bin/new-pytorch-project"

# 3. Render ~/.config/clangd/config.yaml with detected macOS SDK & Metal shim path
MACOS_SDK="$(xcrun --show-sdk-path 2>/dev/null || echo "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk")"
METAL_SHIM_DIR="$HOME/.config/clangd/metal_shim"

sed \
  -e "s|{{MACOS_SDK}}|$MACOS_SDK|g" \
  -e "s|{{METAL_SHIM_DIR}}|$METAL_SHIM_DIR|g" \
  "$REPO_DIR/config/clangd/config.yaml.template" > "$HOME/.config/clangd/config.yaml"

# On macOS, Apple clangd reads user config from ~/Library/Preferences/clangd/config.yaml
mkdir -p "$HOME/Library/Preferences/clangd"
ln -sf "$HOME/.config/clangd/config.yaml" "$HOME/Library/Preferences/clangd/config.yaml"

log "Rendered ~/.config/clangd/config.yaml & linked ~/Library/Preferences/clangd/config.yaml (MACOS_SDK=$MACOS_SDK)"

# 4. Install JetBrainsMono Nerd Font via Homebrew cask (macOS)
if [[ "$SKIP_FONT" == false ]]; then
  if ls "$HOME/Library/Fonts/"*JetBrainsMono*Nerd* >/dev/null 2>&1 || ls /Library/Fonts/*JetBrainsMono*Nerd* >/dev/null 2>&1; then
    log "JetBrainsMono Nerd Font already installed."
  elif command -v brew >/dev/null 2>&1; then
    log "Installing JetBrainsMono Nerd Font via Homebrew cask..."
    HOMEBREW_NO_AUTO_UPDATE=1 brew install --cask font-jetbrains-mono-nerd-font || warn "Font install skipped; set your terminal font manually or set vim.g.have_nerd_font = false."
  fi
fi

# 5. Sync Neovim plugins, Treesitter parsers, and Mason tools headlessly
if [[ "$SKIP_SYNC" == false ]]; then
  if command -v nvim >/dev/null 2>&1; then
    log "Syncing Lazy plugins..."
    nvim --headless "+Lazy! sync" +qa
    log "Installing Mason tools (basedpyright, ruff, debugpy, codelldb, lua-language-server, neocmakelsp, stylua, taplo)..."
    nvim --headless "+MasonToolsInstallSync" +qa
    log "Installing Treesitter parsers..."
    nvim --headless "+TSUpdateSync" +qa || true
  else
    warn "nvim not found in PATH; skipping plugin/Mason sync."
  fi
fi

log "Done! Ensure ~/.local/bin is in your PATH, then run 'nvim', 'new-pytorch-project my_app --sync', or 'new-mlx-project my_kernel --sync'."
