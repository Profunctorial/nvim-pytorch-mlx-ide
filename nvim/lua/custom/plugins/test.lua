-- Integrated Unit Test Runner for PyTorch/MLX (pytest via neotest-python) & C++ (GoogleTest via neotest-gtest)
-- Supports running & debugging individual test functions under the cursor via debugpy / codelldb.

return {
  {
    'nvim-neotest/neotest',
    dependencies = {
      'nvim-neotest/nvim-nio',
      'nvim-lua/plenary.nvim',
      'antoinemadec/FixCursorHold.nvim',
      'nvim-treesitter/nvim-treesitter',
      'nvim-neotest/neotest-python',
      'alfaix/neotest-gtest',
    },
    keys = {
      {
        '<leader>nr',
        function()
          require('neotest').run.run()
        end,
        desc = '[N]eotest: [R]un nearest test',
      },
      {
        '<leader>nf',
        function()
          require('neotest').run.run(vim.fn.expand '%')
        end,
        desc = '[N]eotest: Run all tests in [F]ile',
      },
      {
        '<leader>nd',
        function()
          require('neotest').run.run { strategy = 'dap' }
        end,
        desc = '[N]eotest: [D]ebug nearest test (debugpy / codelldb)',
      },
      {
        '<leader>ns',
        function()
          require('neotest').summary.toggle()
        end,
        desc = '[N]eotest: Toggle [S]ummary tree',
      },
      {
        '<leader>no',
        function()
          require('neotest').output.open { enter = true, auto_close = true }
        end,
        desc = '[N]eotest: Open test [O]utput popup',
      },
      {
        '<leader>nO',
        function()
          require('neotest').output_panel.toggle()
        end,
        desc = '[N]eotest: Toggle [O]utput panel',
      },
      {
        '<leader>nx',
        function()
          require('neotest').run.stop()
        end,
        desc = '[N]eotest: Stop running test',
      },
      {
        '<leader>nw',
        function()
          require('neotest').watch.toggle(vim.fn.expand '%')
        end,
        desc = '[N]eotest: [W]atch file & re-run on save',
      },
      {
        '<leader>nc',
        function()
          require('neotest')
          require('neotest-gtest.executables.ctest').configure_all()
        end,
        desc = '[N]eotest: Auto-[C]onfigure GTest executables from CTest',
      },
      {
        '[n',
        function()
          require('neotest').jump.prev { status = 'failed' }
        end,
        desc = 'Previous failed test',
      },
      {
        ']n',
        function()
          require('neotest').jump.next { status = 'failed' }
        end,
        desc = 'Next failed test',
      },
    },
    config = function()
      local env = require 'custom.env'

      local neotest_python = require 'neotest-python' {
        dap = { justMyCode = false },
        runner = 'pytest',
        args = { '-vv', '--tb=short' },
        python = function()
          return env.get_python()
        end,
      }

      local neotest_gtest = require 'neotest-gtest'
      neotest_gtest.setup {
        root = require('neotest.lib').files.match_root_pattern(
          'compile_commands.json',
          'compile_flags.txt',
          'CMakeLists.txt',
          'Makefile',
          '.git'
        ),
        debug_adapter = 'codelldb',
        mappings = { configure = 'C' },
        is_test_file = function(file_path)
          local name = vim.fn.fnamemodify(file_path, ':t')
          return (
            name:match 'test' ~= nil
            or name:match 'Test' ~= nil
            or name:match '_spec%.' ~= nil
          ) and (name:match '%.cpp$' or name:match '%.cc$' or name:match '%.cxx$' or name:match '%.mm$') ~= nil
        end,
      }

      require('neotest').setup {
        adapters = {
          neotest_python,
          neotest_gtest,
        },
        quickfix = {
          enabled = true,
          open = false,
        },
        status = {
          virtual_text = true,
          signs = true,
        },
      }
    end,
  },
}
