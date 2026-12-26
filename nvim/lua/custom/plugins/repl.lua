-- Interactive Python / IPython REPL with `# %%` Code Cell Execution (iron.nvim)
-- Works in any macOS terminal (Terminal.app, iTerm2, Ghostty, Alacritty, WezTerm, Kitty)
-- and automatically launches IPython or Python from your active `.venv` / `uv` project.

return {
  {
    'Vigemus/iron.nvim',
    ft = { 'python' },
    cmd = { 'IronRepl', 'IronRestart', 'IronFocus', 'IronHide' },
    config = function()
      local iron = require 'iron.core'
      local view = require 'iron.view'
      local common = require 'iron.fts.common'
      local env = require 'custom.env'

      local function python_repl_cmd()
        local py, root = env.get_python()
        if root then
          local ipython = root .. '/bin/ipython'
          if vim.fn.executable(ipython) == 1 then
            return { ipython, '--no-autoindent' }
          end
          return { py }
        end
        if vim.fn.executable 'ipython' == 1 then
          return { 'ipython', '--no-autoindent' }
        end
        local has_pyproject = vim.fs.find('pyproject.toml', { upward = true, type = 'file', path = vim.fn.getcwd() })[1]
        if has_pyproject and vim.fn.executable 'uv' == 1 then
          return { 'uv', 'run', 'python' }
        end
        return { py }
      end

      iron.setup {
        config = {
          scratch_repl = true,
          repl_definition = {
            python = {
              command = python_repl_cmd,
              format = common.bracketed_paste_python,
              block_dividers = { '# %%', '#%%' },
            },
          },
          repl_open_cmd = view.split.vertical.botright '42%',
        },
        keymaps = {
          toggle_repl = '<leader>rr',
          restart_repl = '<leader>rR',
          send_motion = '<leader>rm',
          visual_send = '<leader>rv',
          send_file = '<leader>rf',
          send_line = '<leader>rl',
          send_code_block = '<leader>rc',
          send_code_block_and_move = '<leader>rn',
          interrupt = '<leader>rk',
          exit = '<leader>rq',
          clear = '<leader>rC',
        },
        highlight = {
          italic = true,
        },
        ignore_blank_lines = true,
      }
    end,
    keys = {
      { '<leader>rr', '<cmd>IronRepl<cr>', desc = '[R]EPL: Toggle Python/IPython [R]EPL' },
      { '<leader>rR', '<cmd>IronRestart<cr>', desc = '[R]EPL: [R]estart Python REPL (reload kernels)' },
      { '<leader>rc', desc = '[R]EPL: Send current `# %%` [C]ell' },
      { '<leader>rn', desc = '[R]EPL: Send cell & jump to [N]ext' },
      { '<leader>rl', desc = '[R]EPL: Send current [L]ine' },
      { '<leader>rv', mode = 'v', desc = '[R]EPL: Send [V]isual selection' },
      { '<leader>rf', desc = '[R]EPL: Send entire [F]ile' },
      { '<leader>rk', desc = '[R]EPL: Interrupt ([K]ill) running cell' },
      { '<leader>rC', desc = '[R]EPL: [C]lear REPL screen' },
      { '<leader>rq', desc = '[R]EPL: [Q]uit REPL' },
    },
  },
}
