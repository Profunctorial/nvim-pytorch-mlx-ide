-- PyTorch / MLX / Metal / C++ LSP, VirtualEnv Selector, Completion, Formatting & CMake integration
return {
  -- Autocompletion (blink.cmp + LuaSnip with PyTorch/MLX/Metal snippets)
  {
    'saghen/blink.cmp',
    event = 'VimEnter',
    version = '1.*',
    dependencies = {
      {
        'L3MON4D3/LuaSnip',
        version = '2.*',
        build = (function()
          if vim.fn.has 'win32' == 1 or vim.fn.executable 'make' == 0 then
            return
          end
          return 'make install_jsregexp'
        end)(),
        dependencies = {
          {
            'rafamadriz/friendly-snippets',
            config = function()
              require('luasnip.loaders.from_vscode').lazy_load()
              pcall(require, 'custom.snippets.pytorch_mlx')
              pcall(require, 'custom.snippets.cpp_cuda')
            end,
          },
        },
        opts = {},
      },
      'folke/lazydev.nvim',
    },
    ---@module 'blink.cmp'
    ---@type blink.cmp.Config
    opts = {
      keymap = {
        preset = 'default',
        ['<CR>'] = { 'accept', 'fallback' },
        ['<Tab>'] = { 'snippet_forward', 'select_next', 'fallback' },
        ['<S-Tab>'] = { 'snippet_backward', 'select_prev', 'fallback' },
      },
      appearance = {
        nerd_font_variant = 'mono',
      },
      completion = {
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
        ghost_text = { enabled = false },
      },
      sources = {
        default = { 'lsp', 'path', 'snippets', 'lazydev', 'buffer' },
        providers = {
          lazydev = { module = 'lazydev.integrations.blink', score_offset = 100 },
        },
      },
      snippets = { preset = 'luasnip' },
      fuzzy = { implementation = 'lua' },
      signature = { enabled = true },
    },
  },

  -- Python Virtual Environment Selector (auto-detects uv .venv, conda, pyenv, poetry)
  -- Updates basedpyright, nvim-dap-python, and VIRTUAL_ENV seamlessly.
  {
    'linux-cultist/venv-selector.nvim',
    dependencies = {
      'neovim/nvim-lspconfig',
      'nvim-telescope/telescope.nvim',
      'mfussenegger/nvim-dap-python',
    },
    ft = 'python',
    cmd = { 'VenvSelect', 'VenvSelectCached' },
    opts = {
      options = {
        notify_user_on_venv_activation = true,
        activate_venv_in_terminal = true,
      },
    },
    keys = {
      { '<leader>vs', '<cmd>VenvSelect<cr>', desc = '[V]env: [S]elect Python VirtualEnv (uv / venv / conda)' },
      { '<leader>vc', '<cmd>VenvSelectCached<cr>', desc = '[V]env: Select [C]ached VirtualEnv' },
    },
  },

  -- clangd_extensions: Header/Source switch, AST viewer, Type Hierarchy, Memory Usage (Metal + C++/ObjC++)
  {
    'p00f/clangd_extensions.nvim',
    ft = { 'c', 'cpp', 'objc', 'objcpp', 'metal', 'cuda' },
    opts = {
      ast = {
        role_icons = {
          type = '🄣',
          declaration = '🄓',
          expression = 'expr',
          statement = ';',
          specifier = '🄢',
          ['template argument'] = '🆃',
        },
        kind_icons = {
          Compound = '🄲',
          Recovery = '🅁',
          TranslationUnit = '🅄',
          PackExpansion = '🄿',
          TemplateTypeParm = '🅃',
          TemplateTemplateParm = '🅃',
          TemplateParamObject = '🅃',
        },
      },
    },
  },

  -- Main LSP Configuration (basedpyright + ruff + Apple clangd + taplo + neocmake + lua_ls)
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      { 'mason-org/mason.nvim', opts = {} },
      'mason-org/mason-lspconfig.nvim',
      'WhoIsSethDaniel/mason-tool-installer.nvim',
      { 'j-hui/fidget.nvim', opts = {} },
      'saghen/blink.cmp',
    },
    config = function()
      local env = require 'custom.env'

      -- Diagnostic presentation (Neovim 0.11+ native wrapped virtual_lines)
      local function wrap_diagnostic_text(str, max_width)
        local out = {}
        for para in (str .. '\n'):gmatch '([^\n]*)\n' do
          local line = ''
          for word in para:gmatch '%S+' do
            if #word > max_width then
              if line ~= '' then
                table.insert(out, line)
                line = ''
              end
              for i = 1, #word, max_width do
                table.insert(out, word:sub(i, i + max_width - 1))
              end
            elseif line == '' then
              line = word
            elseif #line + 1 + #word <= max_width then
              line = line .. ' ' .. word
            else
              table.insert(out, line)
              line = word
            end
          end
          if line ~= '' then
            table.insert(out, line)
          end
        end
        return table.concat(out, '\n')
      end

      local function diagnostic_wrap_width(d)
        local min_avail = nil
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          if vim.api.nvim_win_get_buf(win) == d.bufnr then
            local info = vim.fn.getwininfo(win)[1]
            local textoff = info and info.textoff or 6
            local avail = vim.api.nvim_win_get_width(win) - textoff - (d.col or 0) - 8
            if not min_avail or avail < min_avail then
              min_avail = avail
            end
          end
        end
        return math.max(20, min_avail or 72)
      end

      local virtual_lines_cfg = {
        format = function(diagnostic)
          local msg = diagnostic.source and (diagnostic.source .. ': ' .. diagnostic.message) or diagnostic.message
          return wrap_diagnostic_text(msg, diagnostic_wrap_width(diagnostic))
        end,
      }

      local virtual_text_cfg = {
        source = 'if_many',
        spacing = 2,
        format = function(diagnostic)
          return diagnostic.message
        end,
      }

      vim.diagnostic.config {
        severity_sort = true,
        float = { border = 'rounded', source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        } or {},
        virtual_text = false,
        virtual_lines = virtual_lines_cfg,
      }

      vim.api.nvim_create_autocmd('WinResized', {
        group = vim.api.nvim_create_augroup('diagnostic-virtual-lines-rewrap', { clear = true }),
        callback = function()
          if not vim.diagnostic.config().virtual_lines then
            return
          end
          local seen = {}
          for _, win in ipairs(vim.api.nvim_list_wins()) do
            local buf = vim.api.nvim_win_get_buf(win)
            if not seen[buf] and vim.api.nvim_buf_is_valid(buf) then
              seen[buf] = true
              if #vim.diagnostic.get(buf) > 0 then
                vim.diagnostic.show(nil, buf)
              end
            end
          end
        end,
      })

      vim.keymap.set('n', '<leader>td', function()
        local using_lines = vim.diagnostic.config().virtual_lines ~= false
        if using_lines then
          vim.diagnostic.config { virtual_lines = false, virtual_text = virtual_text_cfg }
          vim.notify 'Diagnostics: compact virtual_text'
        else
          vim.diagnostic.config { virtual_lines = virtual_lines_cfg, virtual_text = false }
          vim.notify 'Diagnostics: wrapped virtual_lines'
        end
      end, { desc = '[T]oggle [D]iagnostic virtual lines' })

      -- Keymaps attached whenever an LSP connects to a buffer
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          local telescope = require 'telescope.builtin'
          map('gd', telescope.lsp_definitions, '[G]oto [D]efinition')
          map('grd', telescope.lsp_definitions, '[G]oto [D]efinition')
          map('gr', telescope.lsp_references, '[G]oto [R]eferences')
          map('grr', telescope.lsp_references, '[G]oto [R]eferences')
          map('gI', telescope.lsp_implementations, '[G]oto [I]mplementation')
          map('gri', telescope.lsp_implementations, '[G]oto [I]mplementation')
          map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('<leader>D', telescope.lsp_type_definitions, 'Type [D]efinition')
          map('grt', telescope.lsp_type_definitions, '[G]oto [T]ype Definition')
          map('gO', telescope.lsp_document_symbols, 'Open Document Symbols')
          map('gW', telescope.lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')
          map('grn', vim.lsp.buf.rename, '[R]e[n]ame Symbol')
          map('<leader>cr', vim.lsp.buf.rename, '[C]ode [R]ename')
          map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
          map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })
          map('<leader>cI', vim.lsp.buf.incoming_calls, 'Call Hierarchy: [I]ncoming Calls')
          map('<leader>cO', vim.lsp.buf.outgoing_calls, 'Call Hierarchy: [O]utgoing Calls')
          map('K', vim.lsp.buf.hover, 'Hover Documentation')

          local client = vim.lsp.get_client_by_id(event.data.client_id)

          -- Prevent ruff hover from duplicating basedpyright hover docs
          if client and client.name == 'ruff' then
            client.server_capabilities.hoverProvider = false
          end

          -- Highlight symbol under cursor
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
            local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })
            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })
            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          -- Enable inlay hints by default & provide toggle
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
            vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })
            map('<leader>th', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }, { bufnr = event.buf })
            end, '[T]oggle Inlay [H]ints')
          end

          -- Metal / C++ clangd-specific IDE actions
          if client and client.name == 'clangd' then
            map('<leader>cA', '<cmd>ClangdAST<cr>', 'View Clang [A]ST')
            map('<leader>ci', '<cmd>ClangdSymbolInfo<cr>', 'Show Symbol [I]nfo')
            map('<leader>ct', '<cmd>ClangdTypeHierarchy<cr>', 'Show [T]ype Hierarchy')
            map('<leader>cm', '<cmd>ClangdMemoryUsage<cr>', 'Show clangd [M]emory Usage')
          end
        end,
      })

      -- Smart Header <-> Source switching (supports .metal / .mm / .cpp / .cu <-> .h / .hpp / .cuh)
      local source_exts = { 'metal', 'mm', 'm', 'cpp', 'cc', 'cxx', 'cu', 'c' }
      local header_exts = { 'h', 'hpp', 'hh', 'hxx', 'cuh', 'inl' }

      local function fallback_switch_source_header(path)
        local ext = vim.fn.fnamemodify(path, ':e'):lower()
        local stem = vim.fn.fnamemodify(path, ':t:r')
        local dir = vim.fn.fnamemodify(path, ':h')
        if stem == '' then
          return nil
        end

        local target_exts
        if vim.tbl_contains(source_exts, ext) then
          target_exts = (ext == 'cu') and { 'cuh', 'h', 'hpp', 'hh', 'hxx' } or header_exts
        elseif vim.tbl_contains(header_exts, ext) then
          target_exts = (ext == 'cuh') and { 'cu', 'cpp', 'cc', 'cxx', 'c' } or source_exts
        else
          return nil
        end

        local root = vim.fs.root(path, { 'pyproject.toml', 'compile_commands.json', 'CMakeLists.txt', 'Makefile', '.clangd', '.git' })
          or vim.fn.getcwd()
        local candidate_dirs = { dir }
        for _, sub in ipairs { 'include', 'inc', 'src', 'kernels', 'metal', 'csrc' } do
          table.insert(candidate_dirs, root .. '/' .. sub)
        end

        local seen_dirs = {}
        for _, d in ipairs(candidate_dirs) do
          if not seen_dirs[d] and vim.fn.isdirectory(d) == 1 then
            seen_dirs[d] = true
            for _, te in ipairs(target_exts) do
              local cand = d .. '/' .. stem .. '.' .. te
              if vim.fn.filereadable(cand) == 1 then
                return cand
              end
            end
          end
        end
        return nil
      end

      local function smart_switch_source_header()
        local bufnr = vim.api.nvim_get_current_buf()
        local path = vim.api.nvim_buf_get_name(bufnr)
        if path == '' then
          return
        end
        local clients = vim.lsp.get_clients { bufnr = bufnr, name = 'clangd' }
        local client = clients[1]
        if client then
          local params = vim.lsp.util.make_text_document_params(bufnr)
          client:request('textDocument/switchSourceHeader', params, function(err, result)
            if not err and result and result ~= '' then
              vim.cmd.edit(vim.uri_to_fname(result))
              return
            end
            local fallback = fallback_switch_source_header(path)
            if fallback then
              vim.cmd.edit(vim.fn.fnameescape(fallback))
            else
              vim.notify('Corresponding header/source file not found', vim.log.levels.WARN)
            end
          end, bufnr)
        else
          local fallback = fallback_switch_source_header(path)
          if fallback then
            vim.cmd.edit(vim.fn.fnameescape(fallback))
          else
            vim.notify('Corresponding header/source file not found', vim.log.levels.WARN)
          end
        end
      end

      vim.api.nvim_create_user_command('SwitchSourceHeader', smart_switch_source_header, {
        desc = 'Switch between Metal/C++/ObjC++ header and source file',
      })

      vim.api.nvim_create_autocmd('FileType', {
        pattern = { 'metal', 'c', 'cpp', 'cuda', 'objc', 'objcpp' },
        group = vim.api.nvim_create_augroup('metal-cpp-switch-header', { clear = true }),
        callback = function(ev)
          vim.keymap.set('n', '<leader>ch', smart_switch_source_header, {
            buffer = ev.buf,
            desc = 'Switch [H]eader / Source (.h/.hpp <-> .metal/.mm/.cpp)',
          })
          vim.keymap.set('n', '<A-o>', smart_switch_source_header, {
            buffer = ev.buf,
            desc = 'Switch Header / Source (VS Code Alt+O)',
          })
        end,
      })

      local capabilities = require('blink.cmp').get_lsp_capabilities()

      -- Mason tools (note: ruff, basedpyright, taplo, clang-format are also installed via Homebrew)
      require('mason-tool-installer').setup {
        ensure_installed = {
          'basedpyright',
          'ruff',
          'debugpy',
          'codelldb',
          'lua-language-server',
          'neocmakelsp',
          'stylua',
          'taplo',
        },
        run_on_start = true,
      }

      -- 1. basedpyright: Modern PyTorch & MLX type checker + completions + inlay hints
      vim.lsp.config('basedpyright', {
        capabilities = capabilities,
        before_init = function(_, config)
          local py = env.get_python(config.root_dir)
          config.settings = config.settings or {}
          config.settings.python = config.settings.python or {}
          config.settings.python.pythonPath = py
        end,
        settings = {
          basedpyright = {
            analysis = {
              typeCheckingMode = 'basic',
              autoSearchPaths = true,
              autoImportCompletions = true,
              useLibraryCodeForTypes = true,
              diagnosticMode = 'openFilesOnly',
              inlayHints = {
                variableTypes = true,
                functionReturnTypes = true,
                callArgumentNames = true,
                genericTypes = false,
              },
              diagnosticSeverityOverrides = {
                reportUnusedImport = 'none', -- handled by ruff
                reportUnusedVariable = 'none', -- handled by ruff
                reportDuplicateImport = 'none', -- handled by ruff
              },
            },
          },
        },
      })

      -- 2. ruff: Fast Python linter, import organizer & quickfixes
      vim.lsp.config('ruff', {
        capabilities = capabilities,
        init_options = {
          settings = {
            lineLength = 100,
          },
        },
      })

      -- 3. Apple clangd: Metal (.metal), C++20, Objective-C++ (.mm for MLX/MPS), CUDA
      local clangd_caps = vim.deepcopy(capabilities)
      clangd_caps.offsetEncoding = { 'utf-16' }

      vim.lsp.config('clangd', {
        cmd = {
          'clangd',
          '--enable-config',
          '--background-index',
          '--clang-tidy',
          '--header-insertion=iwyu',
          '--completion-style=detailed',
          '--function-arg-placeholders',
          '--fallback-style=llvm',
          '--all-scopes-completion',
          '--pch-storage=memory',
        },
        filetypes = { 'c', 'cpp', 'objc', 'objcpp', 'metal', 'cuda' },
        root_markers = {
          '.clangd',
          'compile_commands.json',
          'compile_flags.txt',
          'pyproject.toml',
          'CMakeLists.txt',
          '.git',
        },
        capabilities = clangd_caps,
        init_options = {
          usePlaceholders = true,
          completeUnimported = true,
          clangdFileStatus = true,
        },
      })

      -- 4. TOML (pyproject.toml), CMake, Lua
      vim.lsp.config('taplo', { capabilities = capabilities })
      vim.lsp.config('neocmake', { capabilities = capabilities })
      vim.lsp.config('lua_ls', {
        capabilities = capabilities,
        settings = {
          Lua = {
            completion = { callSnippet = 'Replace' },
            diagnostics = { disable = { 'missing-fields' } },
          },
        },
      })

      vim.lsp.enable { 'basedpyright', 'ruff', 'clangd', 'taplo', 'neocmake', 'lua_ls' }
    end,
  },

  -- Autoformatting (Ruff for Python, clang-format for Metal/C++/ObjC++, taplo for TOML, stylua for Lua)
  {
    'stevearc/conform.nvim',
    event = { 'BufWritePre' },
    cmd = { 'ConformInfo' },
    keys = {
      {
        '<leader>f',
        function()
          require('conform').format { async = true, lsp_format = 'fallback' }
        end,
        mode = '',
        desc = '[F]ormat buffer',
      },
      {
        '<leader>tf',
        function()
          vim.g.disable_autoformat = not vim.g.disable_autoformat
          vim.notify('Format on save: ' .. (vim.g.disable_autoformat and 'OFF' or 'ON'))
        end,
        desc = '[T]oggle [F]ormat on save',
      },
    },
    opts = {
      notify_on_error = false,
      format_on_save = function()
        if vim.g.disable_autoformat then
          return nil
        end
        return {
          timeout_ms = 800,
          lsp_format = 'fallback',
        }
      end,
      formatters_by_ft = {
        python = { 'ruff_organize_imports', 'ruff_format' },
        metal = { 'clang-format' },
        c = { 'clang-format' },
        cpp = { 'clang-format' },
        objc = { 'clang-format' },
        objcpp = { 'clang-format' },
        cuda = { 'clang-format' },
        cmake = { 'cmake_format' },
        toml = { 'taplo' },
        lua = { 'stylua' },
      },
    },
  },

  -- CMake IDE integration (for native MLX C++ extensions / PyTorch C++ ops)
  {
    'Civitasv/cmake-tools.nvim',
    dependencies = { 'nvim-lua/plenary.nvim', 'stevearc/overseer.nvim' },
    ft = { 'c', 'cpp', 'objc', 'objcpp', 'metal', 'cuda', 'cmake' },
    cmd = {
      'CMakeGenerate',
      'CMakeBuild',
      'CMakeRun',
      'CMakeDebug',
      'CMakeSelectBuildType',
      'CMakeSelectBuildTarget',
      'CMakeSelectLaunchTarget',
      'CMakeClean',
    },
    opts = {
      cmake_command = 'cmake',
      cmake_regenerate_on_save = false,
      cmake_generate_options = { '-GNinja', '-DCMAKE_EXPORT_COMPILE_COMMANDS=1' },
      cmake_build_directory = 'build/${variant:buildType}',
      cmake_soft_link_compile_commands = true,
      cmake_compile_commands_from_lsp = false,
      cmake_dap_configuration = {
        name = 'CMake Debug (codelldb)',
        type = 'codelldb',
        request = 'launch',
        stopOnEntry = false,
        runInTerminal = false,
      },
      cmake_executor = {
        name = 'quickfix',
        opts = {
          show = 'only_on_error',
          position = 'belowright',
          size = 12,
        },
      },
      cmake_runner = {
        name = 'toggleterm',
        opts = {
          direction = 'horizontal',
          close_on_exit = false,
          auto_scroll = true,
        },
      },
    },
    keys = {
      { '<leader>bg', '<cmd>CMakeGenerate<cr>', desc = '[B]uild: CMake [G]enerate' },
      { '<leader>bb', '<cmd>CMakeBuild<cr>', desc = '[B]uild: CMake [B]uild' },
      { '<leader>br', '<cmd>CMakeRun<cr>', desc = '[B]uild: CMake [R]un' },
      { '<leader>bd', '<cmd>CMakeDebug<cr>', desc = '[B]uild: CMake [D]ebug' },
      { '<leader>bt', '<cmd>CMakeSelectBuildType<cr>', desc = '[B]uild: Select Build [T]ype' },
      { '<leader>bs', '<cmd>CMakeSelectBuildTarget<cr>', desc = '[B]uild: Select Build Target' },
      { '<leader>bl', '<cmd>CMakeSelectLaunchTarget<cr>', desc = '[B]uild: Select [L]aunch Target' },
      { '<leader>bT', '<cmd>CMakeRunTest<cr>', desc = '[B]uild: Run CMake C[T]est Suite' },
      { '<leader>bc', '<cmd>CMakeClean<cr>', desc = '[B]uild: CMake [C]lean' },
    },
  },
}
