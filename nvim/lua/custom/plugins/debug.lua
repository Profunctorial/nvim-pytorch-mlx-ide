-- PyTorch, MLX & Native Apple Silicon (C++/ObjC++) Debugging Experience
-- Supports:
--   1. Python / PyTorch / MLX via debugpy (nvim-dap-python) — auto-uses active .venv / uv
--   2. C++ / Objective-C++ extensions (MLX C++ ops, PyTorch MPS ops) via codelldb
--   3. Attach to running Python process (both debugpy & native codelldb)
--   4. Apple Metal / MLX / PyTorch MPS debug environment toggles:
--        MTL_DEBUG_LAYER=1, MTL_SHADER_VALIDATION=1, MLX_METAL_DEBUG=1,
--        MTL_CAPTURE_ENABLED=1, PYTORCH_ENABLE_MPS_FALLBACK=1

return {
  {
    'mfussenegger/nvim-dap',
    dependencies = {
      'rcarriga/nvim-dap-ui',
      'nvim-neotest/nvim-nio',
      'mfussenegger/nvim-dap-python',

      -- Inline virtual text showing tensor shapes & variable values while stepping
      {
        'theHamsta/nvim-dap-virtual-text',
        opts = {
          enabled = true,
          highlight_changed_variables = true,
          highlight_new_as_changed = true,
          show_stop_reason = true,
          commented = false,
          virt_text_pos = 'eol',
        },
      },

      -- Persist breakpoints, conditional breakpoints & logpoints across restarts
      {
        'Weissle/persistent-breakpoints.nvim',
        event = 'BufReadPost',
        opts = {
          load_breakpoints_event = { 'BufReadPost' },
        },
      },

      -- Instruction-level ARM64 disassembly view inside DAP / DAP-UI
      {
        'Jorenar/nvim-dap-disasm',
        opts = {
          dapui_register = true,
          repl_commands = true,
          sign = 'DapStopped',
          ins_before_memref = 16,
          ins_after_memref = 16,
        },
      },

      'mason-org/mason.nvim',
      'jay-babu/mason-nvim-dap.nvim',
    },
    keys = {
      { '<F5>', function() require('dap').continue() end, desc = 'Debug: Start / Continue' },
      { '<F10>', function() require('dap').step_over() end, desc = 'Debug: Step Over' },
      { '<F11>', function() require('dap').step_into() end, desc = 'Debug: Step Into' },
      { '<F12>', function() require('dap').step_out() end, desc = 'Debug: Step Out' },
      { '<F9>', function() require('persistent-breakpoints.api').toggle_breakpoint() end, desc = 'Debug: Toggle Breakpoint (Persistent)' },
      { '<leader>dc', function() require('dap').continue() end, desc = '[D]ebug: Start / [C]ontinue' },
      { '<leader>dn', function() require('dap').step_over() end, desc = '[D]ebug: Step Over ([N]ext)' },
      { '<leader>di', function() require('dap').step_into() end, desc = '[D]ebug: Step [I]nto' },
      { '<leader>do', function() require('dap').step_out() end, desc = '[D]ebug: Step [O]ut' },
      { '<leader>db', function() require('persistent-breakpoints.api').toggle_breakpoint() end, desc = '[D]ebug: Toggle [B]reakpoint (Persistent)' },
      {
        '<leader>dB',
        function()
          local cond = vim.fn.input 'Breakpoint condition (e.g. step == 10 or x.isnan().any()): '
          if cond ~= '' then
            require('persistent-breakpoints.api').set_conditional_breakpoint(cond)
          end
        end,
        desc = '[D]ebug: Conditional [B]reakpoint (Persistent)',
      },
      {
        '<leader>dl',
        function()
          local msg = vim.fn.input 'Log point message (e.g. shape={x.shape}, dtype={x.dtype}): '
          if msg ~= '' then
            require('persistent-breakpoints.api').set_log_point(msg)
          end
        end,
        desc = '[D]ebug: Set [L]ogpoint (Persistent)',
      },
      {
        '<leader>dC',
        function()
          require('persistent-breakpoints.api').clear_all_breakpoints()
          vim.notify('Cleared all breakpoints', vim.log.levels.INFO)
        end,
        desc = '[D]ebug: [C]lear All Breakpoints',
      },
      { '<leader>dD', '<cmd>DapDisasm<cr>', desc = '[D]ebug: Toggle [D]isassembly View' },
      { '<leader>dE', '<cmd>DapEnv<cr>', desc = '[D]ebug: Set/Toggle [E]nv Vars (Metal/MPS)' },
      { '<leader>dM', '<cmd>DapMetalDebug<cr>', desc = '[D]ebug: Toggle [M]etal Validation & MLX Debug Env' },
      { '<leader>dP', '<cmd>DapMpsFallback<cr>', desc = '[D]ebug: Toggle [P]yTorch MPS Fallback Env' },
      { '<leader>dJ', '<cmd>DapLoadLaunchJson<cr>', desc = '[D]ebug: Load .vscode/launch.[J]son' },
      { '<leader>dr', function() require('dap').run_to_cursor() end, desc = '[D]ebug: [R]un to Cursor' },
      { '<leader>dR', function() require('dap').restart() end, desc = '[D]ebug: [R]estart' },
      { '<leader>dx', function() require('dap').terminate() end, desc = '[D]ebug: Terminate' },
      { '<leader>du', function() require('dapui').toggle() end, desc = '[D]ebug: Toggle [U]I' },
      { '<leader>dv', '<cmd>DapVirtualTextToggle<cr>', desc = '[D]ebug: Toggle [V]irtual Text' },
      {
        '<leader>de',
        function()
          require('dapui').eval(nil, { enter = true })
        end,
        mode = { 'n', 'v' },
        desc = '[D]ebug: [E]valuate expression (inspect tensors)',
      },
      {
        '<leader>dp',
        function()
          require('dap.ui.widgets').hover()
        end,
        desc = '[D]ebug: Hover [P]review variable',
      },
      {
        '<leader>dm',
        function()
          require('dap-python').test_method()
        end,
        desc = '[D]ebug Python: Nearest Test [M]ethod (pytest)',
      },
      {
        '<leader>dK',
        function()
          require('dap-python').test_class()
        end,
        desc = '[D]ebug Python: Test Class',
      },
    },
    config = function()
      local dap = require 'dap'
      local dapui = require 'dapui'
      local dap_python = require 'dap-python'
      local env = require 'custom.env'

      require('mason-nvim-dap').setup {
        automatic_installation = false,
        ensure_installed = { 'python', 'codelldb' },
        handlers = {},
      }

      -- Clean IDE DAP UI layout
      dapui.setup {
        icons = { expanded = '▾', collapsed = '▸', current_frame = '*' },
        controls = {
          icons = {
            pause = '⏸',
            play = '▶',
            step_into = '⏎',
            step_over = '⏭',
            step_out = '⏮',
            step_back = 'b',
            run_last = '▶▶',
            terminate = '⏹',
            disconnect = '⏏',
          },
        },
        layouts = {
          {
            elements = {
              { id = 'scopes', size = 0.40 },
              { id = 'watches', size = 0.25 },
              { id = 'stacks', size = 0.20 },
              { id = 'breakpoints', size = 0.15 },
            },
            position = 'left',
            size = 44,
          },
          {
            elements = {
              { id = 'repl', size = 0.55 },
              { id = 'console', size = 0.45 },
            },
            position = 'bottom',
            size = 14,
          },
        },
      }

      -- Breakpoint & current-line visual signs
      if vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = 'DapBreak' })) then
        vim.api.nvim_set_hl(0, 'DapBreak', { fg = '#F85149' })
      end
      if vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = 'DapStop' })) then
        vim.api.nvim_set_hl(0, 'DapStop', { fg = '#34D399' })
      end
      if vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = 'DapStoppedLine' })) then
        vim.api.nvim_set_hl(0, 'DapStoppedLine', { bg = '#122922' })
      end

      local bp_icons = vim.g.have_nerd_font and {
        Breakpoint = '●',
        BreakpointCondition = '◆',
        BreakpointRejected = '',
        LogPoint = '◉',
        Stopped = '▶',
      } or {
        Breakpoint = 'B',
        BreakpointCondition = 'C',
        BreakpointRejected = 'R',
        LogPoint = 'L',
        Stopped = '>',
      }

      for kind, icon in pairs(bp_icons) do
        local hl = (kind == 'Stopped') and 'DapStop' or 'DapBreak'
        local linehl = (kind == 'Stopped') and 'DapStoppedLine' or ''
        vim.fn.sign_define('Dap' .. kind, { text = icon, texthl = hl, linehl = linehl, numhl = hl })
      end

      dap.listeners.after.event_initialized['dapui_config'] = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated['dapui_config'] = function()
        dapui.close()
      end
      dap.listeners.before.event_exited['dapui_config'] = function()
        dapui.close()
      end

      -- =====================================================================
      -- Configurable Metal / MLX / PyTorch MPS Debug Environment Variables
      -- =====================================================================
      local dap_env = {}

      local function get_dap_env()
        if vim.tbl_isempty(dap_env) then
          return vim.empty_dict()
        end
        return vim.deepcopy(dap_env)
      end

      vim.api.nvim_create_user_command('DapMetalDebug', function()
        if dap_env.MTL_DEBUG_LAYER == '1' then
          dap_env.MTL_DEBUG_LAYER = nil
          dap_env.MTL_SHADER_VALIDATION = nil
          dap_env.MLX_METAL_DEBUG = nil
          vim.notify('DAP env: Metal Validation & MLX Debug OFF', vim.log.levels.INFO)
        else
          dap_env.MTL_DEBUG_LAYER = '1'
          dap_env.MTL_SHADER_VALIDATION = '1'
          dap_env.MLX_METAL_DEBUG = '1'
          vim.notify('DAP env: MTL_DEBUG_LAYER=1 MTL_SHADER_VALIDATION=1 MLX_METAL_DEBUG=1', vim.log.levels.INFO)
        end
      end, { desc = 'Toggle Apple Metal shader validation & MLX debug env for DAP sessions' })

      vim.api.nvim_create_user_command('DapMetalCapture', function()
        if dap_env.MTL_CAPTURE_ENABLED == '1' then
          dap_env.MTL_CAPTURE_ENABLED = nil
          vim.notify('DAP env: MTL_CAPTURE_ENABLED=OFF', vim.log.levels.INFO)
        else
          dap_env.MTL_CAPTURE_ENABLED = '1'
          vim.notify('DAP env: MTL_CAPTURE_ENABLED=1 (Xcode GPU Frame Capture enabled)', vim.log.levels.INFO)
        end
      end, { desc = 'Toggle MTL_CAPTURE_ENABLED=1 for DAP sessions' })

      vim.api.nvim_create_user_command('DapMpsFallback', function()
        if dap_env.PYTORCH_ENABLE_MPS_FALLBACK == '1' then
          dap_env.PYTORCH_ENABLE_MPS_FALLBACK = nil
          vim.notify('DAP env: PYTORCH_ENABLE_MPS_FALLBACK=OFF', vim.log.levels.INFO)
        else
          dap_env.PYTORCH_ENABLE_MPS_FALLBACK = '1'
          vim.notify('DAP env: PYTORCH_ENABLE_MPS_FALLBACK=1', vim.log.levels.INFO)
        end
      end, { desc = 'Toggle PYTORCH_ENABLE_MPS_FALLBACK=1 for PyTorch MPS DAP sessions' })

      vim.api.nvim_create_user_command('DapEnv', function(opts)
        local input = opts.args
        if input == '' then
          local current = {}
          for k, v in pairs(dap_env) do
            table.insert(current, k .. '=' .. v)
          end
          table.sort(current)
          input = vim.fn.input(
            'DAP env (KEY=VAL space-separated, or "clear"): ',
            #current > 0 and table.concat(current, ' ') or 'MTL_DEBUG_LAYER=1 MTL_SHADER_VALIDATION=1'
          )
        end
        if input == '' then
          return
        end
        if vim.trim(input) == 'clear' then
          dap_env = {}
          vim.notify('Cleared all DAP environment overrides', vim.log.levels.INFO)
          return
        end
        for token in input:gmatch '%S+' do
          local k, v = token:match '^([%w_]+)=(.*)$'
          if k then
            dap_env[k] = (v == '') and nil or v
          end
        end
        local summary = {}
        for k, v in pairs(dap_env) do
          table.insert(summary, k .. '=' .. v)
        end
        table.sort(summary)
        vim.notify('DAP env: ' .. (#summary > 0 and table.concat(summary, ' ') or '(empty)'), vim.log.levels.INFO)
      end, { nargs = '*', desc = 'Set environment variables for DAP launch sessions' })

      -- =====================================================================
      -- 1. Python / PyTorch / MLX Debugger (debugpy via nvim-dap-python)
      -- =====================================================================
      local debugpy_python = vim.fn.stdpath 'data' .. '/mason/packages/debugpy/venv/bin/python'
      if vim.fn.executable(debugpy_python) ~= 1 then
        debugpy_python = env.get_python()
      end
      dap_python.setup(debugpy_python)
      dap_python.test_runner = 'pytest'
      dap_python.resolve_python = function()
        return env.get_python()
      end

      dap.configurations.python = {
        {
          type = 'python',
          request = 'launch',
          name = 'Python: Launch Current File (PyTorch / MLX)',
          program = '${file}',
          pythonPath = function()
            return env.get_python()
          end,
          env = get_dap_env,
          console = 'integratedTerminal',
          justMyCode = true,
        },
        {
          type = 'python',
          request = 'launch',
          name = 'Python: Launch Current File (Step Into PyTorch / MLX Internals)',
          program = '${file}',
          pythonPath = function()
            return env.get_python()
          end,
          env = get_dap_env,
          console = 'integratedTerminal',
          justMyCode = false,
        },
        {
          type = 'python',
          request = 'launch',
          name = 'Python: Launch with Arguments',
          program = '${file}',
          args = function()
            local args_string = vim.fn.input 'Arguments: '
            return vim.split(args_string, '%s+', { trimempty = true })
          end,
          pythonPath = function()
            return env.get_python()
          end,
          env = get_dap_env,
          console = 'integratedTerminal',
          justMyCode = true,
        },
        {
          type = 'python',
          request = 'launch',
          name = 'Python: Pytest Current File',
          module = 'pytest',
          args = { '${file}', '-s', '-v' },
          pythonPath = function()
            return env.get_python()
          end,
          env = get_dap_env,
          console = 'integratedTerminal',
          justMyCode = true,
        },
      }

      -- =====================================================================
      -- 2. Native C++ / Objective-C++ Debugger (codelldb — MLX/PyTorch C++ ops)
      -- =====================================================================
      local mason_bin = vim.fn.stdpath 'data' .. '/mason/bin/'
      dap.adapters.codelldb = {
        type = 'server',
        port = '${port}',
        executable = {
          command = mason_bin .. 'codelldb',
          args = { '--port', '${port}' },
        },
      }

      local last_program = nil
      local last_args = ''

      local function find_default_binary()
        local cwd = vim.fn.getcwd()
        local dirs = {
          cwd .. '/build/debug',
          cwd .. '/build/relwithdebinfo',
          cwd .. '/build/release',
          cwd .. '/build',
          cwd,
        }
        local best_path, best_mtime = nil, -1
        for _, dir in ipairs(dirs) do
          if vim.fn.isdirectory(dir) == 1 then
            for name, typ in vim.fs.dir(dir) do
              if
                typ == 'file'
                and not name:match '%.[oa]$'
                and not name:match '%.dylib$'
                and not name:match '%.so$'
                and not name:match '%.metallib$'
                and not name:match '%.txt$'
                and not name:match '%.json$'
                and not name:match '^%.'
              then
                local full = dir .. '/' .. name
                local st = vim.uv.fs_stat(full)
                if st and bit.band(st.mode, 73) ~= 0 and env.is_native_binary(full) then
                  local mtime = st.mtime and st.mtime.sec or 0
                  if mtime > best_mtime then
                    best_mtime = mtime
                    best_path = full
                  end
                end
              end
            end
          end
        end
        return best_path or (cwd .. '/')
      end

      local function pick_program()
        local default_path = last_program or find_default_binary()
        local prog = vim.fn.input('Path to executable: ', default_path, 'file')
        if prog and prog ~= '' then
          last_program = prog
        end
        return prog
      end

      local function pick_args()
        local input = vim.fn.input('Program arguments (optional): ', last_args)
        last_args = input or ''
        if last_args == '' then
          return {}
        end
        return vim.split(last_args, '%s+', { trimempty = true })
      end

      local cpp_configs = {
        {
          name = 'C++/ObjC++: Launch with codelldb',
          type = 'codelldb',
          request = 'launch',
          program = pick_program,
          args = pick_args,
          env = get_dap_env,
          cwd = '${workspaceFolder}',
          stopOnEntry = false,
        },
        {
          name = 'C++/ObjC++: Attach codelldb to Python/MLX/PyTorch PID',
          type = 'codelldb',
          request = 'attach',
          pid = require('dap.utils').pick_process,
          cwd = '${workspaceFolder}',
        },
      }

      dap.configurations.cpp = cpp_configs
      dap.configurations.c = cpp_configs
      dap.configurations.objcpp = cpp_configs
      dap.configurations.objc = cpp_configs

      -- .vscode/launch.json support
      local vscode_dap = require 'dap.ext.vscode'
      vscode_dap.type_to_filetypes = vim.tbl_extend('force', vscode_dap.type_to_filetypes or {}, {
        python = { 'python' },
        debugpy = { 'python' },
        codelldb = { 'cpp', 'c', 'objcpp', 'objc' },
        lldb = { 'cpp', 'c', 'objcpp', 'objc' },
      })

      vim.api.nvim_create_user_command('DapLoadLaunchJson', function()
        local launch_path = vim.fn.getcwd() .. '/.vscode/launch.json'
        if vim.fn.filereadable(launch_path) ~= 1 then
          vim.notify('No .vscode/launch.json found in ' .. vim.fn.getcwd(), vim.log.levels.WARN)
          return
        end
        local ok, cfgs = pcall(vscode_dap.getconfigs, launch_path)
        if not ok then
          vim.notify('Failed to parse .vscode/launch.json: ' .. tostring(cfgs), vim.log.levels.ERROR)
          return
        end
        vim.notify(string.format('Detected %d config(s) in .vscode/launch.json (available via <F5>)', #(cfgs or {})), vim.log.levels.INFO)
      end, { desc = 'Inspect / verify VS Code .vscode/launch.json configurations for nvim-dap' })
    end,
  },
}
