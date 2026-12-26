-- Static, Kernel & Profiling Analysis Suite for PyTorch, MLX & Apple Metal Engineering
--
-- Metal / MLX Kernel Engineering:
--   1. Live Apple `xcrun metal` compiler diagnostics on `.metal` files (via nvim-lint)
--   2. :MetalCheck (<leader>am)         — full `xcrun metal -Wall -Wextra` check -> Trouble/Quickfix
--   3. :MetalViewAir (<leader>aA)       — Godbolt-style Metal AIR LLVM IR viewer w/ bidirectional `!dbg` line sync
--   4. :MetalMetallibInfo (<leader>aM)  — compile `.air` -> `.metallib` & inspect via `xcrun metal-objdump`
--   5. :MlxRunKernel (<leader>ak)       — run current MLX/PyTorch script via active `.venv` or `uv run`
--   6. :MlxValidate (<leader>aV)        — run with `MTL_DEBUG_LAYER=1 MTL_SHADER_VALIDATION=1` (Metal GPU sanitizer)
--   7. :MlxDebugMetal (<leader>aK)      — run with `MLX_METAL_DEBUG=1` (MLX Metal JIT & dispatch debug)
--   8. :MlxMetalCapture (<leader>aG)    — run with `MTL_CAPTURE_ENABLED=1` & open `.gputrace` in Xcode GPU Debugger
--
-- Python / PyTorch & Host Apple Silicon Analysis:
--   9. :RuffCheckProject (<leader>ar)   — workspace-wide `ruff check` -> Trouble/Quickfix
--  10. :BasedPyrightCheck (<leader>ap)  — workspace-wide `basedpyright` type check -> Trouble/Quickfix
--  11. :PyTorchProfile (<leader>aP)     — CPU/Python profiling (`py-spy` or `cProfile -s cumtime`)
--  12. :InstrumentsProfile (<leader>aI) — Apple `xctrace` ("Metal System Trace" / "Time Profiler") -> Instruments
--  13. :HostViewAsm (<leader>aS)        — Apple Silicon ARM64 assembly (`clang++ -O3 -mcpu=native`) w/ `.loc` sync
--  14. :ClangTidyFile / :ClangStaticAnalyze / :BearGenerate

return {
  {
    'mfussenegger/nvim-lint',
    event = { 'BufReadPre', 'BufNewFile' },
    config = function()
      local lint = require 'lint'
      local env = require 'custom.env'

      -- =====================================================================
      -- Helper Utilities
      -- =====================================================================
      local function normalize_path(p)
        return vim.fs.normalize(vim.fn.fnamemodify(p, ':p'))
      end

      local function open_scratch(title, lines, ft)
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          local b = vim.api.nvim_win_get_buf(win)
          if vim.bo[b].buftype == 'nofile' and vim.fn.fnamemodify(vim.api.nvim_buf_get_name(b), ':t') == title then
            vim.api.nvim_set_current_win(win)
            vim.bo[b].modifiable = true
            vim.api.nvim_buf_set_lines(b, 0, -1, false, lines)
            vim.bo[b].modifiable = false
            vim.wo[win].list = false
            vim.wo[win].wrap = true
            vim.wo[win].breakindent = true
            return b, win
          end
        end
        vim.cmd 'vnew'
        local buf = vim.api.nvim_get_current_buf()
        local win = vim.api.nvim_get_current_win()
        vim.bo[buf].buftype = 'nofile'
        vim.bo[buf].bufhidden = 'wipe'
        vim.bo[buf].swapfile = false
        vim.bo[buf].modifiable = true
        pcall(vim.api.nvim_buf_set_name, buf, title)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        if ft then
          vim.bo[buf].filetype = ft
        end
        vim.bo[buf].modifiable = false
        vim.wo[win].list = false
        vim.wo[win].wrap = true
        vim.wo[win].breakindent = true
        vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, silent = true, desc = 'Close scratch window' })
        return buf, win
      end

      local function run_to_quickfix(title, cmd, efm)
        vim.notify('Running ' .. title .. '...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            local output = ((res.stdout or '') .. '\n' .. (res.stderr or ''))
            local lines = vim.split(output, '\n', { trimempty = true })
            if #lines == 0 then
              vim.notify(title .. ': No issues found!', vim.log.levels.INFO)
              return
            end
            vim.fn.setqflist({}, ' ', {
              title = title,
              lines = lines,
              efm = efm,
            })
            local qf = vim.fn.getqflist()
            local valid = vim.tbl_filter(function(item)
              return item.valid == 1
            end, qf)
            if #valid > 0 then
              vim.fn.setqflist({}, 'r', { title = title, items = valid })
              vim.cmd 'Trouble qflist open'
              vim.notify(string.format('%s: %d finding(s)', title, #valid), vim.log.levels.WARN)
            elseif res.code == 0 then
              vim.notify(title .. ': No issues found!', vim.log.levels.INFO)
            else
              open_scratch(title .. ' Output', lines, 'text')
            end
          end)
        end)
      end

      local function demangle_symbol(sym, cache)
        if not sym or not sym:match '^_Z' then
          return nil
        end
        if cache[sym] ~= nil then
          return cache[sym] or nil
        end
        if vim.fn.executable 'c++filt' ~= 1 then
          cache[sym] = false
          return nil
        end
        local out = vim.fn.system { 'c++filt', sym }
        local demangled = vim.trim(out or '')
        if vim.v.shell_error == 0 and demangled ~= '' and demangled ~= sym then
          cache[sym] = demangled
          return demangled
        end
        cache[sym] = false
        return nil
      end

      -- Check if a .metal file is an MLX kernel body fragment (`// mlx:body`)
      -- rather than a standalone Metal shader with `kernel void ...`.
      local function is_mlx_body_fragment(bufnr)
        local first_lines = vim.api.nvim_buf_get_lines(bufnr, 0, 12, false)
        for _, line in ipairs(first_lines) do
          if line:match '^%s*//%s*mlx:body' then
            return true
          end
        end
        return false
      end

      -- =====================================================================
      -- 1. Live Apple `xcrun metal` Compiler Linter for `.metal` Files
      -- =====================================================================
      local metal_severities = {
        error = vim.diagnostic.severity.ERROR,
        ['fatal error'] = vim.diagnostic.severity.ERROR,
        warning = vim.diagnostic.severity.WARN,
        note = vim.diagnostic.severity.INFO,
      }

      lint.linters.xcrun_metal = {
        name = 'xcrun metal',
        cmd = 'xcrun',
        stdin = false,
        append_fname = true,
        args = { '-sdk', 'macosx', 'metal', '-std=metal3.1', '-Wall', '-fno-color-diagnostics', '-fsyntax-only' },
        stream = 'stderr',
        ignore_exitcode = true,
        parser = function(output, bufnr)
          local diagnostics = {}
          local buf_path = normalize_path(vim.api.nvim_buf_get_name(bufnr))
          for line in vim.gsplit(output or '', '\n', { plain = true }) do
            local file, lnum, col, sev, msg = line:match '^([^:]+):(%d+):(%d+):%s+([%w%s]+):%s+(.+)$'
            if file and lnum and col and sev and msg then
              local sev_key = vim.trim(sev):lower()
              if metal_severities[sev_key] and normalize_path(file) == buf_path then
                table.insert(diagnostics, {
                  lnum = math.max(0, tonumber(lnum) - 1),
                  col = math.max(0, tonumber(col) - 1),
                  severity = metal_severities[sev_key],
                  source = 'xcrun metal',
                  message = msg,
                })
              end
            end
          end
          return diagnostics
        end,
      }

      lint.linters_by_ft = {
        metal = { 'xcrun_metal' },
      }

      vim.g.metal_auto_lint = true
      local lint_augroup = vim.api.nvim_create_augroup('metal-auto-lint', { clear = true })
      vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost' }, {
        group = lint_augroup,
        pattern = '*.metal',
        callback = function(ev)
          if
            vim.g.metal_auto_lint
            and vim.bo[ev.buf].modifiable
            and vim.fn.executable 'xcrun' == 1
            and vim.fn.filereadable(vim.api.nvim_buf_get_name(ev.buf)) == 1
            and not is_mlx_body_fragment(ev.buf)
          then
            lint.try_lint 'xcrun_metal'
          end
        end,
      })

      vim.keymap.set('n', '<leader>tl', function()
        vim.g.metal_auto_lint = not vim.g.metal_auto_lint
        vim.notify('Auto xcrun metal lint: ' .. (vim.g.metal_auto_lint and 'ON' or 'OFF'))
      end, { desc = '[T]oggle Auto Metal Compiler [L]int' })

      -- =====================================================================
      -- 2. :MetalCheck — Full Apple Metal Compiler Diagnostics -> Trouble
      -- =====================================================================
      vim.api.nvim_create_user_command('MetalCheck', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.metal$' then
          vim.notify('Open a .metal file to run xcrun metal check', vim.log.levels.WARN)
          return
        end
        if is_mlx_body_fragment(0) then
          vim.notify('This file is an // mlx:body fragment (compiled dynamically by mx.fast.metal_kernel). Run the Python caller (<leader>ak) to compile it.', vim.log.levels.INFO)
          return
        end
        local std = (opts.args ~= '' and opts.args) or 'metal3.1'
        local cmd = {
          'xcrun', '-sdk', 'macosx', 'metal',
          '-std=' .. std,
          '-Wall', '-Wextra',
          '-fno-color-diagnostics',
          '-fsyntax-only',
          file,
        }
        run_to_quickfix('xcrun metal (' .. std .. ')', cmd, '%f:%l:%c: %t%*[^:]: %m')
      end, { nargs = '?', desc = 'Compile-check current .metal kernel with Apple xcrun metal' })

      -- =====================================================================
      -- Bidirectional Godbolt-style Source <-> IR/ASM Line Sync Engine
      -- =====================================================================
      local loc_ns = vim.api.nvim_create_namespace 'kernel_disasm_loc'
      vim.api.nvim_set_hl(0, 'KernelDisasmLocHighlight', { default = true, link = 'Visual' })

      local function attach_disasm_loc(disasm_buf, disasm_win, src_win, lines, parser)
        if vim.api.nvim_win_is_valid(disasm_win) then
          vim.wo[disasm_win].list = false
          vim.wo[disasm_win].wrap = true
          vim.wo[disasm_win].breakindent = true
        end

        vim.api.nvim_buf_clear_namespace(disasm_buf, loc_ns, 0, -1)
        local _, disasm_to_src, src_to_disasm = parser(lines)

        local function clear_highlights()
          for _, b in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(b) then
              vim.api.nvim_buf_clear_namespace(b, loc_ns, 0, -1)
            end
          end
        end

        local function highlight_line(buf, lnum)
          if not vim.api.nvim_buf_is_valid(buf) then
            return
          end
          local line_count = vim.api.nvim_buf_line_count(buf)
          if lnum < 1 or lnum > line_count then
            return
          end
          pcall(vim.api.nvim_buf_set_extmark, buf, loc_ns, lnum - 1, 0, {
            line_hl_group = 'KernelDisasmLocHighlight',
          })
        end

        local function find_buf_for_file(path)
          for _, b in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(b) then
              local name = vim.api.nvim_buf_get_name(b)
              if name ~= '' and normalize_path(name) == path then
                return b
              end
            end
          end
          return nil
        end

        local function sync_from_disasm()
          clear_highlights()
          if not vim.api.nvim_buf_is_valid(disasm_buf) then
            return
          end
          local cur_lnum = vim.api.nvim_win_get_cursor(0)[1]
          local loc = disasm_to_src[cur_lnum]
          if not loc then
            return
          end
          local target_buf = find_buf_for_file(loc.file)
          if target_buf then
            highlight_line(target_buf, loc.line)
          end
          local sibling_lines = src_to_disasm[loc.file] and src_to_disasm[loc.file][loc.line]
          if sibling_lines then
            for _, dl in ipairs(sibling_lines) do
              highlight_line(disasm_buf, dl)
            end
          end
        end

        local function sync_from_source(buf)
          if not vim.api.nvim_buf_is_valid(disasm_buf) then
            return
          end
          local name = vim.api.nvim_buf_get_name(buf)
          if name == '' then
            return
          end
          local path = normalize_path(name)
          local file_map = src_to_disasm[path]
          if not file_map then
            return
          end
          clear_highlights()
          local cur_lnum = vim.api.nvim_win_get_cursor(0)[1]
          local target_lines = file_map[cur_lnum]
          if not target_lines or #target_lines == 0 then
            return
          end
          for _, dl in ipairs(target_lines) do
            highlight_line(disasm_buf, dl)
          end
          for _, w in ipairs(vim.api.nvim_list_wins()) do
            if vim.api.nvim_win_get_buf(w) == disasm_buf then
              local top = vim.fn.line('w0', w)
              local bot = vim.fn.line('w$', w)
              if target_lines[1] < top or target_lines[1] > bot then
                pcall(vim.api.nvim_win_set_cursor, w, { target_lines[1], 0 })
              end
              break
            end
          end
        end

        local function jump_to_source()
          local cur_lnum = vim.api.nvim_win_get_cursor(0)[1]
          local loc = disasm_to_src[cur_lnum]
          if not loc then
            for i = cur_lnum, math.max(1, cur_lnum - 20), -1 do
              if disasm_to_src[i] then
                loc = disasm_to_src[i]
                break
              end
            end
          end
          if not loc then
            vim.notify('No debug source location for this IR/ASM line', vim.log.levels.INFO)
            return
          end
          local target_win = nil
          for _, w in ipairs(vim.api.nvim_list_wins()) do
            local b = vim.api.nvim_win_get_buf(w)
            if b ~= disasm_buf then
              local name = vim.api.nvim_buf_get_name(b)
              if name ~= '' and normalize_path(name) == loc.file then
                target_win = w
                break
              end
            end
          end
          if not target_win and src_win and vim.api.nvim_win_is_valid(src_win) and vim.api.nvim_win_get_buf(src_win) ~= disasm_buf then
            target_win = src_win
          end
          if target_win then
            vim.api.nvim_set_current_win(target_win)
          else
            vim.cmd 'wincmd p'
          end
          local cur_name = vim.api.nvim_buf_get_name(0)
          if cur_name == '' or normalize_path(cur_name) ~= loc.file then
            vim.cmd('edit ' .. vim.fn.fnameescape(loc.file))
          end
          local line_count = vim.api.nvim_buf_line_count(0)
          local target_line = math.min(math.max(1, loc.line), line_count)
          pcall(vim.api.nvim_win_set_cursor, 0, { target_line, 0 })
          vim.cmd 'normal! zz'
        end

        vim.keymap.set('n', '<CR>', jump_to_source, { buffer = disasm_buf, silent = true, desc = 'Jump to kernel source line' })
        vim.keymap.set('n', 'gd', jump_to_source, { buffer = disasm_buf, silent = true, desc = 'Jump to kernel source line' })

        local group = vim.api.nvim_create_augroup('KernelDisasmLocSync_' .. disasm_buf, { clear = true })
        vim.api.nvim_create_autocmd({ 'CursorMoved', 'BufEnter' }, {
          group = group,
          buffer = disasm_buf,
          callback = sync_from_disasm,
        })
        vim.api.nvim_create_autocmd({ 'CursorMoved', 'BufEnter' }, {
          group = group,
          callback = function(ev)
            if ev.buf ~= disasm_buf then
              sync_from_source(ev.buf)
            end
          end,
        })
        vim.api.nvim_create_autocmd('BufWipeout', {
          group = group,
          buffer = disasm_buf,
          callback = function()
            clear_highlights()
            pcall(vim.api.nvim_del_augroup_by_id, group)
          end,
        })

        sync_from_disasm()
      end

      -- =====================================================================
      -- 3. :MetalViewAir — Godbolt-style Metal AIR LLVM IR Viewer w/ `!dbg` Sync
      -- =====================================================================
      local function parse_air_dbg_loc(raw_lines, fallback_file)
        -- Collect !DIFile, !DISubprogram -> file, !DILexicalBlock -> scope, !DILocation(line:, scope:)
        local di_files = {}
        local scope_to_file = {}
        local scope_parent = {}
        local di_locs = {}

        for _, line in ipairs(raw_lines) do
          local id, fname, dir = line:match '^!(%d+)%s*=%s*!DIFile%(filename:%s*"([^"]+)",%s*directory:%s*"([^"]*)"'
          if id and fname then
            local full = (dir ~= '' and not fname:match '^/') and (dir .. '/' .. fname) or fname
            di_files[tonumber(id)] = normalize_path(full)
          end
          local sp_id, file_ref = line:match '^!(%d+)%s*=.*!DISubprogram%(.*file:%s*!(%d+)'
          if sp_id and file_ref then
            scope_to_file[tonumber(sp_id)] = tonumber(file_ref)
          end
          local lb_id, lb_scope, lb_file = line:match '^!(%d+)%s*=.*!DILexicalBlock[a-zA-Z]*%(.*scope:%s*!(%d+),%s*file:%s*!(%d+)'
          if lb_id and lb_file then
            scope_to_file[tonumber(lb_id)] = tonumber(lb_file)
            scope_parent[tonumber(lb_id)] = tonumber(lb_scope)
          end
          local loc_id, lnum, lscope = line:match '^!(%d+)%s*=%s*!DILocation%(line:%s*(%d+),.*scope:%s*!(%d+)'
          if loc_id and lnum and lscope then
            di_locs[tonumber(loc_id)] = { line = tonumber(lnum), scope = tonumber(lscope) }
          end
        end

        local function resolve_scope_file(scope_id)
          local cur = scope_id
          local guard = 0
          while cur and guard < 20 do
            local fid = scope_to_file[cur]
            if fid and di_files[fid] then
              return di_files[fid]
            end
            cur = scope_parent[cur]
            guard = guard + 1
          end
          return fallback_file
        end

        local ir_to_src = {}
        local src_to_ir = {}

        for i, line in ipairs(raw_lines) do
          local dbg_id = line:match '!dbg%s*!(%d+)'
          if dbg_id then
            local loc = di_locs[tonumber(dbg_id)]
            if loc and loc.line > 0 then
              local path = resolve_scope_file(loc.scope)
              local entry = { file = path, line = loc.line, col = 0 }
              ir_to_src[i] = entry
              src_to_ir[path] = src_to_ir[path] or {}
              src_to_ir[path][loc.line] = src_to_ir[path][loc.line] or {}
              table.insert(src_to_ir[path][loc.line], i)
            end
          end
        end

        return di_files, ir_to_src, src_to_ir
      end

      vim.api.nvim_create_user_command('MetalViewAir', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.metal$' then
          vim.notify('Open a .metal file to inspect Apple AIR LLVM IR', vim.log.levels.WARN)
          return
        end
        if is_mlx_body_fragment(0) then
          vim.notify('Open a standalone .metal file with `kernel void ...` to view AIR IR', vim.log.levels.WARN)
          return
        end
        local src_win = vim.api.nvim_get_current_win()
        local std = (opts.args ~= '' and opts.args) or 'metal3.1'
        local tmp_ll = '/tmp/nvim_metal_air.ll'
        local cmd = {
          'xcrun', '-sdk', 'macosx', 'metal',
          '-std=' .. std,
          '-O2',
          '-gline-tables-only',
          '-S', '-emit-llvm',
          file,
          '-o', tmp_ll,
        }
        vim.notify('Compiling Metal AIR LLVM IR (' .. std .. ' -O2)...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            if res.code ~= 0 then
              local err = vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n')
              open_scratch('Metal AIR Compile Error', err, 'text')
              return
            end
            local raw_lines = vim.fn.readfile(tmp_ll)
            local norm_file = normalize_path(file)
            local air_buf, air_win = open_scratch('AIR (' .. std .. '): ' .. vim.fn.fnamemodify(file, ':t'), raw_lines, 'llvm')
            attach_disasm_loc(air_buf, air_win, src_win, raw_lines, function(ls)
              return parse_air_dbg_loc(ls, norm_file)
            end)
          end)
        end)
      end, { nargs = '?', desc = 'Compile .metal to Apple AIR LLVM IR (-O2) with Godbolt line sync' })

      -- =====================================================================
      -- 4. :MetalMetallibInfo — Build .air -> .metallib & Inspect via metal-objdump
      -- =====================================================================
      vim.api.nvim_create_user_command('MetalMetallibInfo', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.metal$' then
          vim.notify('Open a .metal file to build and inspect its .metallib archive', vim.log.levels.WARN)
          return
        end
        local std = (opts.args ~= '' and opts.args) or 'metal3.1'
        local tmp_air = '/tmp/nvim_kernel.air'
        local tmp_lib = '/tmp/nvim_kernel.metallib'
        vim.notify('Building .metallib & inspecting with metal-objdump...', vim.log.levels.INFO)
        vim.system({ 'xcrun', '-sdk', 'macosx', 'metal', '-std=' .. std, '-O2', '-c', file, '-o', tmp_air }, { text = true }, function(r1)
          if r1.code ~= 0 then
            vim.schedule(function()
              open_scratch('Metal Compile Error', vim.split((r1.stderr or '') .. '\n' .. (r1.stdout or ''), '\n'), 'text')
            end)
            return
          end
          vim.system({ 'xcrun', '-sdk', 'macosx', 'metallib', tmp_air, '-o', tmp_lib }, { text = true }, function(r2)
            if r2.code ~= 0 then
              vim.schedule(function()
                open_scratch('Metallib Error', vim.split((r2.stderr or '') .. '\n' .. (r2.stdout or ''), '\n'), 'text')
              end)
              return
            end
            vim.system({ 'xcrun', '-sdk', 'macosx', 'metal-readobj', '--file-headers', '--symbols', '--sections', tmp_lib }, { text = true }, function(r3)
              vim.schedule(function()
                local lines = {
                  '=== Apple Metal .metallib Archive Report ===',
                  'Source   : ' .. file,
                  'Standard : ' .. std,
                  'Metallib : ' .. tmp_lib,
                  string.rep('-', 72),
                }
                vim.list_extend(lines, vim.split((r3.stdout or '') .. '\n' .. (r3.stderr or ''), '\n'))
                open_scratch('Metallib Info: ' .. vim.fn.fnamemodify(file, ':t'), lines, 'text')
              end)
            end)
          end)
        end)
      end, { nargs = '?', desc = 'Compile .metal -> .metallib and inspect kernel metadata via metal-objdump' })

      -- =====================================================================
      -- 5-8. MLX & PyTorch Kernel Execution, Metal Validation & Xcode GPU Capture
      -- =====================================================================
      local function shell_join(parts)
        return table.concat(vim.tbl_map(vim.fn.shellescape, parts), ' ')
      end

      local function run_python_in_term(env_prefix, script, extra_args)
        local file = (script and script ~= '') and script or vim.fn.expand '%:p'
        if not file:match '%.py$' then
          file = vim.fn.input('Python / MLX script to run: ', vim.fn.getcwd() .. '/', 'file')
          if not file or file == '' then
            return
          end
        end
        local cmd_parts = env.python_cmd_prefix(vim.fs.dirname(file))
        table.insert(cmd_parts, file)
        local full_cmd = (env_prefix ~= '' and (env_prefix .. ' ') or '') .. shell_join(cmd_parts)
        if extra_args and extra_args ~= '' then
          full_cmd = full_cmd .. ' ' .. extra_args
        end
        vim.cmd('botright 16split | terminal ' .. full_cmd)
      end

      vim.api.nvim_create_user_command('MlxRunKernel', function(opts)
        run_python_in_term('', '', opts.args)
      end, { nargs = '*', desc = 'Run current MLX / PyTorch Python script via active .venv or uv' })

      vim.api.nvim_create_user_command('MlxValidate', function(opts)
        run_python_in_term('MTL_DEBUG_LAYER=1 MTL_SHADER_VALIDATION=1', '', opts.args)
      end, { nargs = '*', desc = 'Run current MLX/PyTorch script with Apple Metal Debug Layer & Shader Validation' })

      vim.api.nvim_create_user_command('MlxDebugMetal', function(opts)
        run_python_in_term('MLX_METAL_DEBUG=1', '', opts.args)
      end, { nargs = '*', desc = 'Run current MLX script with MLX_METAL_DEBUG=1 (shader compile/dispatch debug)' })

      vim.api.nvim_create_user_command('MlxMetalCapture', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.py$' then
          file = vim.fn.input('Python script calling mx.metal.start_capture(...): ', vim.fn.getcwd() .. '/', 'file')
          if not file or file == '' then
            return
          end
        end
        local cmd_parts = env.python_cmd_prefix(vim.fs.dirname(file))
        table.insert(cmd_parts, file)
        local run_cmd = 'MTL_CAPTURE_ENABLED=1 ' .. shell_join(cmd_parts)
        if opts.args ~= '' then
          run_cmd = run_cmd .. ' ' .. opts.args
        end
        -- After capture completes, automatically open the newest .gputrace in Xcode if created
        local wrapped = run_cmd
          .. ' && latest=$(ls -dt *.gputrace 2>/dev/null | head -n 1); '
          .. 'if [ -n "$latest" ]; then echo "Opening $latest in Xcode GPU Debugger..."; open "$latest"; fi'
        vim.cmd('botright 16split | terminal ' .. wrapped)
      end, { nargs = '*', desc = 'Run with MTL_CAPTURE_ENABLED=1 and open generated .gputrace in Xcode' })

      -- =====================================================================
      -- 9-10. Project-wide Ruff & BasedPyright Checks -> Trouble
      -- =====================================================================
      vim.api.nvim_create_user_command('RuffCheckProject', function()
        if vim.fn.executable 'ruff' ~= 1 then
          vim.notify('ruff not found in PATH', vim.log.levels.ERROR)
          return
        end
        run_to_quickfix('ruff check', { 'ruff', 'check', '--output-format=concise', vim.fn.getcwd() }, '%f:%l:%c: %m')
      end, { desc = 'Run project-wide ruff lint check -> Trouble/Quickfix' })

      vim.api.nvim_create_user_command('BasedPyrightCheck', function()
        local bin = vim.fn.exepath 'basedpyright'
        if bin == '' then
          vim.notify('basedpyright not found in PATH', vim.log.levels.ERROR)
          return
        end
        local py = env.get_python()
        run_to_quickfix('basedpyright', { bin, '--pythonpath', py, vim.fn.getcwd() }, '%*\\s%f:%l:%c - %t%*[^:]: %m')
      end, { desc = 'Run project-wide basedpyright typecheck -> Trouble/Quickfix' })

      -- =====================================================================
      -- 11-12. Profiling: Python cProfile/py-spy & Apple Instruments (xctrace)
      -- =====================================================================
      vim.api.nvim_create_user_command('PyTorchProfile', function(opts)
        local file = vim.fn.expand '%:p'
        if not file:match '%.py$' then
          file = vim.fn.input('Python script to profile: ', vim.fn.getcwd() .. '/', 'file')
          if not file or file == '' then
            return
          end
        end
        local cmd_parts = env.python_cmd_prefix(vim.fs.dirname(file))
        local cmd
        if vim.fn.executable 'py-spy' == 1 then
          local svg = '/tmp/nvim_pyspy_profile.svg'
          cmd = string.format(
            'py-spy record -o %s -- %s %s %s && open %s',
            vim.fn.shellescape(svg),
            shell_join(cmd_parts),
            vim.fn.shellescape(file),
            opts.args or '',
            vim.fn.shellescape(svg)
          )
        else
          vim.list_extend(cmd_parts, { '-m', 'cProfile', '-s', 'cumtime', file })
          cmd = shell_join(cmd_parts) .. (opts.args ~= '' and (' ' .. opts.args) or '')
        end
        vim.cmd('botright 18split | terminal ' .. cmd)
      end, { nargs = '*', desc = 'Profile current Python/PyTorch/MLX script (py-spy flamegraph or cProfile)' })

      vim.api.nvim_create_user_command('InstrumentsProfile', function(opts)
        if vim.fn.executable 'xcrun' ~= 1 then
          vim.notify('xcrun / Instruments not found', vim.log.levels.ERROR)
          return
        end
        local file = vim.fn.expand '%:p'
        if not file:match '%.py$' then
          file = vim.fn.input('Python script to trace with Instruments: ', vim.fn.getcwd() .. '/', 'file')
          if not file or file == '' then
            return
          end
        end
        local template = (opts.args ~= '' and opts.args) or 'Metal System Trace'
        local trace_out = '/tmp/nvim_instruments_' .. os.time() .. '.trace'
        local py = env.get_python(vim.fs.dirname(file))
        local cmd = string.format(
          'xcrun xctrace record --template %s --output %s --launch -- %s %s && open %s',
          vim.fn.shellescape(template),
          vim.fn.shellescape(trace_out),
          vim.fn.shellescape(py),
          vim.fn.shellescape(file),
          vim.fn.shellescape(trace_out)
        )
        vim.cmd('botright 16split | terminal ' .. cmd)
      end, {
        nargs = '?',
        complete = function()
          return { 'Metal System Trace', 'Time Profiler', 'Allocations', 'CPU Counters' }
        end,
        desc = 'Record Apple Instruments trace (default: Metal System Trace) and open in Instruments.app',
      })

      -- =====================================================================
      -- 13. :HostViewAsm — Apple Silicon ARM64 Assembly Viewer w/ `.loc` Sync
      -- =====================================================================
      local function parse_arm64_asm_loc(lines)
        local file_table = {}
        for _, line in ipairs(lines) do
          local fid, path = line:match '^%s*%.file%s+(%d+)%s+"([^"]+)"$'
          if fid and path then
            file_table[tonumber(fid)] = normalize_path(path)
          else
            local fid2, dir2, name2 = line:match '^%s*%.file%s+(%d+)%s+"([^"]+)"%s+"([^"]+)"'
            if fid2 and dir2 and name2 then
              file_table[tonumber(fid2)] = normalize_path(dir2 .. '/' .. name2)
            end
          end
        end

        local asm_to_src = {}
        local src_to_asm = {}
        local current_loc = nil

        for i, line in ipairs(lines) do
          local fid, lnum = line:match '^%s*%.loc%s+(%d+)%s+(%d+)'
          if fid and lnum then
            local resolved = file_table[tonumber(fid)]
            if resolved then
              current_loc = { file = resolved, line = tonumber(lnum), col = 0 }
              asm_to_src[i] = current_loc
            else
              current_loc = nil
            end
          elseif line:match '^%s*%.cfi_endproc' or line:match '^%s*%.section%s' then
            current_loc = nil
          elseif current_loc and line:match '%S' and not line:match '^%s*[;%.]' and not line:match '^%s*[%w_%.]+:$' then
            asm_to_src[i] = current_loc
            src_to_asm[current_loc.file] = src_to_asm[current_loc.file] or {}
            src_to_asm[current_loc.file][current_loc.line] = src_to_asm[current_loc.file][current_loc.line] or {}
            table.insert(src_to_asm[current_loc.file][current_loc.line], i)
          end
        end
        return file_table, asm_to_src, src_to_asm
      end

      local function format_arm64_asm(raw_lines)
        local demangle_cache = {}
        local out = {}
        for _, raw in ipairs(raw_lines) do
          local t = vim.trim(raw)
          local skip = t:match '^%.cfi_'
            or t:match '^%.p2align'
            or t:match '^%.addrsig'
            or t:match '^%.build_version'
            or t:match '^%.subsections_via_symbols'
            or t:match '^%.Ltmp'
            or t:match '^%.Lfunc_'
            or t:match '^%.section%s+__DWARF'
            or t:match '^%.byte%s'
            or t:match '^%.short%s'
            or t:match '^%.long%s'
            or t:match '^%.quad%s'
            or t:match '^%.asciz%s'
          if not skip then
            local sym = t:match '^_?(_Z[%w_]+):'
            if sym then
              local demangled = demangle_symbol(sym, demangle_cache)
              if demangled then
                if #out > 0 and out[#out] ~= '' then
                  table.insert(out, '')
                end
                table.insert(out, '; ' .. demangled)
              end
              table.insert(out, t)
            else
              table.insert(out, (raw:gsub('\t', '    '):gsub('%s+$', '')))
            end
          end
        end
        return out
      end

      vim.api.nvim_create_user_command('HostViewAsm', function(opts)
        local file = vim.fn.expand '%:p'
        if not (file:match '%.cpp$' or file:match '%.cc$' or file:match '%.cxx$' or file:match '%.c$' or file:match '%.mm$') then
          vim.notify('Open a C/C++/ObjC++ file to inspect Apple Silicon ARM64 assembly', vim.log.levels.WARN)
          return
        end
        local src_win = vim.api.nvim_get_current_win()
        local opt_flag = (opts.args ~= '' and opts.args) or '-O3'
        local tmp_asm = '/tmp/nvim_arm64_host.s'
        local cmd = {
          'clang++',
          '-std=c++20',
          opt_flag,
          '-mcpu=native',
          '-g',
          '-S',
          '-fno-asynchronous-unwind-tables',
          file,
          '-o', tmp_asm,
        }
        vim.notify('Compiling Apple Silicon ARM64 assembly (' .. opt_flag .. ' -mcpu=native)...', vim.log.levels.INFO)
        vim.system(cmd, { text = true }, function(res)
          vim.schedule(function()
            if res.code ~= 0 then
              open_scratch('ARM64 ASM Compile Error', vim.split((res.stderr or '') .. '\n' .. (res.stdout or ''), '\n'), 'text')
              return
            end
            local lines = format_arm64_asm(vim.fn.readfile(tmp_asm))
            local asm_buf, asm_win = open_scratch('ARM64 ASM (' .. opt_flag .. '): ' .. vim.fn.fnamemodify(file, ':t'), lines, 'asm')
            attach_disasm_loc(asm_buf, asm_win, src_win, lines, parse_arm64_asm_loc)
          end)
        end)
      end, { nargs = '?', desc = 'Compile C/C++ file to Apple Silicon ARM64 assembly (-O3 -mcpu=native) w/ .loc sync' })

      -- =====================================================================
      -- 14. C++ Static Analysis & Bear compile_commands.json Generator
      -- =====================================================================
      vim.api.nvim_create_user_command('ClangTidyFile', function()
        local file = vim.fn.expand '%:p'
        if file == '' then
          return
        end
        if vim.fn.executable 'clang-tidy' ~= 1 then
          vim.notify('clang-tidy not found (install via `brew install llvm`)', vim.log.levels.WARN)
          return
        end
        run_to_quickfix('clang-tidy', { 'clang-tidy', file, '--', '-std=c++20', '-Wall', '-Wextra' }, '%f:%l:%c: %t%*[^:]: %m')
      end, { desc = 'Run standalone clang-tidy on current C/C++ file' })

      vim.api.nvim_create_user_command('ClangStaticAnalyze', function()
        local file = vim.fn.expand '%:p'
        if file == '' then
          return
        end
        local cmd = {
          'clang++', '--analyze', '-std=c++20',
          '-fno-color-diagnostics', '-fmessage-length=0',
          '-Xanalyzer', '-analyzer-output=text',
          '-Xanalyzer', '-analyzer-checker=core,cplusplus,deadcode,unix,security,optin.performance',
          file, '-o', '/tmp/nvim_clang_analyze.plist',
        }
        run_to_quickfix('Clang Static Analyzer', cmd, '%f:%l:%c: %t%*[^:]: %m')
      end, { desc = 'Run Clang Static Analyzer on current C/C++ file' })

      vim.api.nvim_create_user_command('BearGenerate', function(opts)
        if vim.fn.executable 'bear' ~= 1 then
          vim.notify('bear not found (install via `brew install bear`)', vim.log.levels.ERROR)
          return
        end
        local build_cmd = (opts.args ~= '' and opts.args) or 'make -B'
        vim.cmd('botright 14split | terminal bear -- ' .. build_cmd)
      end, { nargs = '*', desc = 'Run bear -- <build_cmd> to generate compile_commands.json' })

      -- =====================================================================
      -- Keymaps (<leader>a* Analysis / Metal / MLX / Profiling)
      -- =====================================================================
      vim.keymap.set('n', '<leader>am', '<cmd>MetalCheck<cr>', { desc = '[A]nalysis: [M]etal Compiler Check (xcrun metal)' })
      vim.keymap.set('n', '<leader>aA', '<cmd>MetalViewAir<cr>', { desc = '[A]nalysis: View Metal [A]IR LLVM IR (line sync)' })
      vim.keymap.set('n', '<leader>aM', '<cmd>MetalMetallibInfo<cr>', { desc = '[A]nalysis: Inspect .[M]etallib (metal-objdump)' })
      vim.keymap.set('n', '<leader>ak', '<cmd>MlxRunKernel<cr>', { desc = '[A]nalysis: Run MLX/PyTorch [K]ernel Script' })
      vim.keymap.set('n', '<leader>aV', '<cmd>MlxValidate<cr>', { desc = '[A]nalysis: Metal Shader [V]alidation (GPU Sanitizer)' })
      vim.keymap.set('n', '<leader>aK', '<cmd>MlxDebugMetal<cr>', { desc = '[A]nalysis: Run w/ MLX_METAL_DEBUG=1 ([K]ernel JIT)' })
      vim.keymap.set('n', '<leader>aG', '<cmd>MlxMetalCapture<cr>', { desc = '[A]nalysis: Xcode Metal [G]PU Frame Capture (.gputrace)' })
      vim.keymap.set('n', '<leader>ar', '<cmd>RuffCheckProject<cr>', { desc = '[A]nalysis: Project-wide [R]uff Lint -> Trouble' })
      vim.keymap.set('n', '<leader>ap', '<cmd>BasedPyrightCheck<cr>', { desc = '[A]nalysis: Project-wide Based[P]yright -> Trouble' })
      vim.keymap.set('n', '<leader>aP', '<cmd>PyTorchProfile<cr>', { desc = '[A]nalysis: [P]rofile Python/PyTorch (py-spy / cProfile)' })
      vim.keymap.set('n', '<leader>aI', '<cmd>InstrumentsProfile<cr>', { desc = '[A]nalysis: Apple [I]nstruments (Metal System Trace)' })
      vim.keymap.set('n', '<leader>aS', '<cmd>HostViewAsm<cr>', { desc = '[A]nalysis: View Apple [S]ilicon ARM64 Host ASM' })
      vim.keymap.set('n', '<leader>at', '<cmd>ClangTidyFile<cr>', { desc = '[A]nalysis: Run clang-[t]idy on C++ file' })
      vim.keymap.set('n', '<leader>as', '<cmd>ClangStaticAnalyze<cr>', { desc = '[A]nalysis: Clang [S]tatic Analyzer' })
      vim.keymap.set('n', '<leader>ab', '<cmd>BearGenerate<cr>', { desc = '[A]nalysis: [B]ear compile_commands.json' })
    end,
  },
}
