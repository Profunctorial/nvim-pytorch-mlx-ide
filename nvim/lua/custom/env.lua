-- Shared Python / Virtualenv / uv / Metal environment detection helpers
-- Used consistently by lualine, overseer, iron.nvim, nvim-dap-python, neotest-python, and analysis.lua

local M = {}

--- Locate the best Python executable for the current buffer/project.
--- Priority:
---   1. Active VIRTUAL_ENV (including venv-selector.nvim selection)
---   2. Active CONDA_PREFIX
---   3. Nearest project-local `.venv/bin/python` or `venv/bin/python`
---   4. Fallback to `python3` in PATH
---@param start_path? string
---@return string python_bin
---@return string|nil venv_root
function M.get_python(start_path)
  local venv = vim.env.VIRTUAL_ENV
  if venv and venv ~= '' and vim.fn.executable(venv .. '/bin/python') == 1 then
    return venv .. '/bin/python', venv
  end

  local conda = vim.env.CONDA_PREFIX
  if conda and conda ~= '' and vim.fn.executable(conda .. '/bin/python') == 1 then
    return conda .. '/bin/python', conda
  end

  local dir = start_path
  if not dir or dir == '' then
    local bufname = vim.api.nvim_buf_get_name(0)
    dir = (bufname ~= '' and vim.fs.dirname(bufname)) or vim.fn.getcwd()
  end

  local local_venv = vim.fs.find({ '.venv', 'venv' }, {
    upward = true,
    type = 'directory',
    path = dir,
  })[1]
  if local_venv and vim.fn.executable(local_venv .. '/bin/python') == 1 then
    return local_venv .. '/bin/python', local_venv
  end

  local py3 = vim.fn.exepath 'python3'
  return (py3 ~= '' and py3 or 'python3'), nil
end

--- Return a short human-readable label for the active Python environment (for lualine).
---@return string
function M.get_venv_label()
  local _, root = M.get_python()
  if not root then
    return ''
  end
  local name = vim.fn.fnamemodify(root, ':t')
  if name == '.venv' or name == 'venv' then
    local parent = vim.fn.fnamemodify(root, ':h:t')
    return parent ~= '' and (parent .. '/' .. name) or name
  end
  return name
end

--- Build a command prefix to run a Python script/module inside the project's environment.
--- Uses the detected `.venv/bin/python` if present, otherwise `uv run python` when `pyproject.toml` + `uv` exist.
---@param start_path? string
---@return string[]
function M.python_cmd_prefix(start_path)
  local py, root = M.get_python(start_path)
  if root then
    return { py }
  end
  local dir = start_path or vim.fn.getcwd()
  local has_pyproject = vim.fs.find('pyproject.toml', { upward = true, type = 'file', path = dir })[1]
  if has_pyproject and vim.fn.executable 'uv' == 1 then
    return { 'uv', 'run', 'python' }
  end
  return { py }
end

--- Detect whether a file is an executable Mach-O (macOS) or ELF (Linux) binary.
---@param path string
---@return boolean
function M.is_native_binary(path)
  local fd = vim.uv.fs_open(path, 'r', 438)
  if not fd then
    return false
  end
  local magic = vim.uv.fs_read(fd, 4, 0)
  vim.uv.fs_close(fd)
  if not magic or #magic < 4 then
    return false
  end
  -- ELF, 64-bit Mach-O LE/BE, 32-bit Mach-O LE/BE, Universal Fat Mach-O
  return magic == '\127ELF'
    or magic == '\207\250\237\254'
    or magic == '\254\237\250\207'
    or magic == '\206\250\237\254'
    or magic == '\202\254\186\190'
    or magic == '\190\186\254\202'
end

return M
