-- Apple Silicon / PyTorch / MLX Colorscheme for Neovim
-- Deep dark charcoal foundation (#0F1112) paired with Apple Silicon sky cyan (#38BDF8),
-- Metal emerald (#34D399), and PyTorch flame coral (#F97316) semantic accents.

vim.cmd 'highlight clear'
if vim.fn.exists 'syntax_on' == 1 then
  vim.cmd 'syntax reset'
end

vim.o.termguicolors = true
vim.o.background = 'dark'
vim.g.colors_name = 'silicon'

local c = {
  -- Surfaces
  bg = '#0F1112',
  bg_dark = '#0A0C0D',
  bg_float = '#15181B',
  bg_highlight = '#1B2026',
  bg_visual = '#193245',
  bg_search = '#1D445E',
  bg_incsearch = '#38BDF8',
  bg_pmenu_sel = '#1A3042',
  border = '#2B323B',

  -- Foreground & Neutrals
  fg = '#E6EDF3',
  fg_dark = '#B0BAC4',
  fg_muted = '#7D8792',
  comment = '#636E7B',
  gutter = '#464F57',
  nontext = '#2E363C',

  -- Brand Accents (Apple Silicon Cyan, Metal Emerald, PyTorch Flame)
  accent = '#38BDF8',         -- Apple Silicon electric sky (UI primary, decorators, macros)
  accent_bright = '#7DD3FC',  -- Bright sky highlight
  accent_dim = '#1D6487',     -- Subtle scope/border accent
  metal = '#34D399',          -- Metal emerald (MSL qualifiers, GPU builtins, success)
  torch = '#F97316',          -- PyTorch flame orange (numbers, constants, booleans)
  coral = '#FB7185',          -- Soft coral (keywords / control flow)

  -- Semantic Code Accents
  blue = '#6CB6FF',           -- Functions & kernels
  cyan = '#4FD1C5',           -- Types & classes
  teal = '#5EEAD4',           -- Built-in GPU vars / self / cls / thread_position_in_grid
  sky = '#9CDCFE',            -- Fields & properties
  gold = '#E8C98D',           -- Function parameters
  amber = '#E5C07B',          -- Strings
  purple = '#C594F9',         -- Modules, imports, namespaces, special escapes
  red = '#F85149',            -- Errors / deletes
  warn = '#E3B341',           -- Warnings
  info = '#58A6FF',           -- Info

  -- Diff & Git backgrounds
  diff_add = '#122B22',
  diff_change = '#142538',
  diff_delete = '#2D1418',
  diff_text = '#1F3A56',
}

local function hl(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

-- ============================================================================
-- Core Editor UI
-- ============================================================================
hl('Normal', { fg = c.fg, bg = c.bg })
hl('NormalNC', { fg = c.fg, bg = c.bg })
hl('NormalFloat', { fg = c.fg, bg = c.bg_float })
hl('FloatBorder', { fg = c.accent, bg = c.bg_float })
hl('FloatTitle', { fg = c.bg_dark, bg = c.accent, bold = true })
hl('Cursor', { fg = c.bg_dark, bg = c.accent })
hl('lCursor', { fg = c.bg_dark, bg = c.accent })
hl('CursorLine', { bg = c.bg_highlight })
hl('CursorColumn', { bg = c.bg_highlight })
hl('ColorColumn', { bg = c.bg_float })
hl('LineNr', { fg = c.gutter })
hl('CursorLineNr', { fg = c.accent, bold = true })
hl('SignColumn', { fg = c.gutter, bg = c.bg })
hl('FoldColumn', { fg = c.gutter, bg = c.bg })
hl('Folded', { fg = c.fg_muted, bg = c.bg_float })
hl('WinSeparator', { fg = c.border })
hl('VertSplit', { fg = c.border })
hl('StatusLine', { fg = c.fg, bg = c.bg_float })
hl('StatusLineNC', { fg = c.fg_muted, bg = c.bg_dark })
hl('TabLine', { fg = c.fg_muted, bg = c.bg_dark })
hl('TabLineFill', { bg = c.bg_dark })
hl('TabLineSel', { fg = c.bg_dark, bg = c.accent, bold = true })
hl('WinBar', { fg = c.fg_dark, bg = c.bg })
hl('WinBarNC', { fg = c.fg_muted, bg = c.bg })

hl('Visual', { bg = c.bg_visual })
hl('VisualNOS', { bg = c.bg_visual })
hl('Search', { fg = c.fg, bg = c.bg_search })
hl('IncSearch', { fg = c.bg_dark, bg = c.bg_incsearch, bold = true })
hl('CurSearch', { fg = c.bg_dark, bg = c.accent_bright, bold = true })
hl('Substitute', { fg = c.bg_dark, bg = c.torch, bold = true })
hl('MatchParen', { fg = c.accent_bright, bg = c.bg_visual, bold = true })

hl('Pmenu', { fg = c.fg, bg = c.bg_float })
hl('PmenuSel', { fg = c.fg, bg = c.bg_pmenu_sel, bold = true })
hl('PmenuSbar', { bg = c.bg_highlight })
hl('PmenuThumb', { bg = c.accent_dim })

hl('NonText', { fg = c.nontext })
hl('Whitespace', { fg = c.nontext })
hl('SpecialKey', { fg = c.nontext })
hl('EndOfBuffer', { fg = c.bg })
hl('Conceal', { fg = c.fg_muted })
hl('Directory', { fg = c.blue, bold = true })
hl('Title', { fg = c.accent, bold = true })
hl('Question', { fg = c.accent })
hl('MoreMsg', { fg = c.metal })
hl('ModeMsg', { fg = c.accent, bold = true })
hl('WarningMsg', { fg = c.warn })
hl('ErrorMsg', { fg = c.red, bold = true })
hl('QuickFixLine', { bg = c.bg_visual, bold = true })

hl('DiffAdd', { bg = c.diff_add })
hl('DiffChange', { bg = c.diff_change })
hl('DiffDelete', { fg = c.red, bg = c.diff_delete })
hl('DiffText', { bg = c.diff_text })

-- ============================================================================
-- Standard Syntax Groups
-- ============================================================================
hl('Comment', { fg = c.comment })
hl('Constant', { fg = c.torch })
hl('String', { fg = c.amber })
hl('Character', { fg = c.amber })
hl('Number', { fg = c.torch })
hl('Boolean', { fg = c.torch, bold = true })
hl('Float', { fg = c.torch })

hl('Identifier', { fg = c.fg })
hl('Function', { fg = c.blue })

hl('Statement', { fg = c.purple, italic = true })
hl('Conditional', { fg = c.purple, italic = true })
hl('Repeat', { fg = c.purple, italic = true })
hl('Label', { fg = c.purple })
hl('Operator', { fg = c.fg_dark })
hl('Keyword', { fg = c.purple, italic = true })
hl('Exception', { fg = c.coral, italic = true })

hl('PreProc', { fg = c.metal })
hl('Include', { fg = c.metal, italic = true })
hl('Define', { fg = c.metal, bold = true })
hl('Macro', { fg = c.accent, bold = true })
hl('PreCondit', { fg = c.metal, italic = true })

hl('Type', { fg = c.cyan })
hl('StorageClass', { fg = c.metal, italic = true })
hl('Structure', { fg = c.cyan })
hl('Typedef', { fg = c.cyan })

hl('Special', { fg = c.accent })
hl('SpecialChar', { fg = c.accent })
hl('Tag', { fg = c.accent })
hl('Delimiter', { fg = c.fg_muted })
hl('SpecialComment', { fg = c.fg_muted, italic = true })
hl('Debug', { fg = c.torch })

hl('Underlined', { underline = true })
hl('Bold', { bold = true })
hl('Italic', { italic = true })
hl('Error', { fg = c.red })
hl('Todo', { fg = c.bg_dark, bg = c.accent, bold = true })

-- ============================================================================
-- Treesitter Highlights (Python / PyTorch / MLX / Metal / C++ / LLVM AIR)
-- ============================================================================
hl('@comment', { link = 'Comment' })
hl('@comment.documentation', { fg = c.fg_muted })
hl('@comment.todo', { fg = c.bg_dark, bg = c.accent, bold = true })
hl('@comment.warning', { fg = c.bg_dark, bg = c.warn, bold = true })
hl('@comment.error', { fg = c.fg, bg = c.red, bold = true })
hl('@comment.note', { fg = c.bg_dark, bg = c.metal, bold = true })

hl('@keyword', { fg = c.purple, italic = true })
hl('@keyword.coroutine', { fg = c.purple, italic = true })
hl('@keyword.function', { fg = c.purple, italic = true })
hl('@keyword.operator', { fg = c.purple, italic = true })
hl('@keyword.import', { fg = c.metal, italic = true })
hl('@keyword.type', { fg = c.purple, italic = true })
hl('@keyword.modifier', { fg = c.metal, italic = true, bold = true })
hl('@keyword.repeat', { fg = c.purple, italic = true })
hl('@keyword.return', { fg = c.coral, italic = true })
hl('@keyword.conditional', { fg = c.purple, italic = true })
hl('@keyword.directive', { fg = c.metal })
hl('@keyword.directive.define', { fg = c.metal, bold = true })
hl('@type.qualifier', { fg = c.metal, italic = true })

hl('@type', { fg = c.cyan })
hl('@type.builtin', { fg = c.cyan })
hl('@type.definition', { fg = c.cyan, bold = true })
hl('@module', { fg = c.sky })
hl('@namespace', { fg = c.sky })
hl('@attribute', { fg = c.accent, italic = true })
hl('@attribute.builtin', { fg = c.accent, bold = true })

hl('@function', { fg = c.blue })
hl('@function.call', { fg = c.blue })
hl('@function.builtin', { fg = c.accent, bold = true })
hl('@function.method', { fg = c.blue })
hl('@function.method.call', { fg = c.blue })
hl('@function.macro', { fg = c.metal, bold = true })
hl('@constructor', { fg = c.cyan })

hl('@variable', { fg = c.fg })
hl('@variable.builtin', { fg = c.teal, italic = true })
hl('@variable.parameter', { fg = c.gold })
hl('@variable.member', { fg = c.sky })
hl('@property', { fg = c.sky })

hl('@constant', { fg = c.torch })
hl('@constant.builtin', { fg = c.torch, bold = true })
hl('@constant.macro', { fg = c.metal, bold = true })
hl('@string', { fg = c.amber })
hl('@string.documentation', { fg = '#8B9A82' })
hl('@string.escape', { fg = c.accent })
hl('@string.special', { fg = c.accent })
hl('@character', { fg = c.amber })
hl('@number', { fg = c.torch })
hl('@number.float', { fg = c.torch })
hl('@boolean', { fg = c.torch, bold = true })

hl('@operator', { fg = c.fg_dark })
hl('@punctuation.delimiter', { fg = c.fg_muted })
hl('@punctuation.bracket', { fg = c.fg_dark })
hl('@punctuation.special', { fg = c.accent })

hl('@markup.heading', { fg = c.accent, bold = true })
hl('@markup.strong', { bold = true })
hl('@markup.italic', { italic = true })
hl('@markup.emphasis', { italic = true })
hl('@markup.raw', { fg = c.amber })
hl('@markup.link', { fg = c.blue, underline = true })

-- ============================================================================
-- LSP Semantic Tokens (basedpyright + clangd Metal/C++)
-- ============================================================================
hl('@lsp.type.keyword', { fg = c.purple, italic = true })
hl('@lsp.type.modifier', { fg = c.metal, italic = true, bold = true })
hl('@lsp.type.macro', { fg = c.metal, bold = true })
hl('@lsp.type.decorator', { fg = c.accent, italic = true })
hl('@lsp.type.function', { fg = c.blue })
hl('@lsp.type.method', { fg = c.blue })
hl('@lsp.type.class', { fg = c.cyan })
hl('@lsp.type.struct', { fg = c.cyan })
hl('@lsp.type.enum', { fg = c.cyan })
hl('@lsp.type.enumMember', { fg = c.torch })
hl('@lsp.type.typeParameter', { fg = c.teal, italic = true })
hl('@lsp.type.namespace', { fg = c.sky })
hl('@lsp.type.parameter', { fg = c.gold })
hl('@lsp.type.property', { fg = c.sky })
hl('@lsp.type.variable', { fg = c.fg })
hl('@lsp.typemod.variable.defaultLibrary', { fg = c.teal, bold = true })
hl('@lsp.typemod.function.defaultLibrary', { fg = c.accent })
hl('@lsp.typemod.keyword.async', { fg = c.purple, italic = true })

-- Diagnostics & References
hl('DiagnosticError', { fg = c.red })
hl('DiagnosticWarn', { fg = c.warn })
hl('DiagnosticInfo', { fg = c.info })
hl('DiagnosticHint', { fg = c.metal })
hl('DiagnosticOk', { fg = c.metal })
hl('DiagnosticVirtualTextError', { fg = c.red, bg = '#241416' })
hl('DiagnosticVirtualTextWarn', { fg = c.warn, bg = '#241E12' })
hl('DiagnosticVirtualTextInfo', { fg = c.info, bg = '#131E29' })
hl('DiagnosticVirtualTextHint', { fg = c.metal, bg = '#11241E' })
hl('DiagnosticUnderlineError', { undercurl = true, sp = c.red })
hl('DiagnosticUnderlineWarn', { undercurl = true, sp = c.warn })
hl('DiagnosticUnderlineInfo', { undercurl = true, sp = c.info })
hl('DiagnosticUnderlineHint', { undercurl = true, sp = c.metal })

hl('LspReferenceText', { bg = '#1F262D' })
hl('LspReferenceRead', { bg = '#1F262D' })
hl('LspReferenceWrite', { bg = '#1A3042' })
hl('LspSignatureActiveParameter', { fg = c.accent_bright, bold = true, underline = true })
hl('LspInlayHint', { fg = '#5E6A75', bg = '#14181B', italic = true })

-- ============================================================================
-- IDE Plugins
-- ============================================================================
hl('TelescopeNormal', { fg = c.fg, bg = c.bg_dark })
hl('TelescopeBorder', { fg = c.border, bg = c.bg_dark })
hl('TelescopePromptNormal', { fg = c.fg, bg = c.bg_float })
hl('TelescopePromptBorder', { fg = c.accent, bg = c.bg_float })
hl('TelescopePromptTitle', { fg = c.bg_dark, bg = c.accent, bold = true })
hl('TelescopeResultsTitle', { fg = c.fg_dark, bg = c.bg_dark })
hl('TelescopePreviewTitle', { fg = c.bg_dark, bg = c.metal, bold = true })
hl('TelescopeSelection', { bg = c.bg_visual, bold = true })
hl('TelescopeSelectionCaret', { fg = c.accent, bg = c.bg_visual })
hl('TelescopeMatching', { fg = c.accent_bright, bold = true })

hl('NeoTreeNormal', { fg = c.fg_dark, bg = c.bg_dark })
hl('NeoTreeNormalNC', { fg = c.fg_dark, bg = c.bg_dark })
hl('NeoTreeDirectoryIcon', { fg = c.accent })
hl('NeoTreeDirectoryName', { fg = c.fg })
hl('NeoTreeRootName', { fg = c.accent, bold = true })
hl('NeoTreeGitAdded', { fg = c.metal })
hl('NeoTreeGitModified', { fg = c.warn })
hl('NeoTreeGitDeleted', { fg = c.red })
hl('NeoTreeCursorLine', { bg = c.bg_highlight })

hl('TreesitterContext', { bg = c.bg_float })
hl('TreesitterContextLineNumber', { fg = c.accent, bg = c.bg_float })
hl('TreesitterContextBottom', { underline = true, sp = c.border })

hl('GitSignsAdd', { fg = c.metal })
hl('GitSignsChange', { fg = c.info })
hl('GitSignsDelete', { fg = c.red })

hl('WhichKey', { fg = c.accent, bold = true })
hl('WhichKeyGroup', { fg = c.metal })
hl('WhichKeyDesc', { fg = c.fg })
hl('WhichKeySeparator', { fg = c.gutter })
hl('WhichKeyFloat', { bg = c.bg_float })

hl('BlinkCmpMenu', { fg = c.fg, bg = c.bg_float })
hl('BlinkCmpMenuBorder', { fg = c.border, bg = c.bg_float })
hl('BlinkCmpMenuSelection', { bg = c.bg_pmenu_sel, bold = true })
hl('BlinkCmpDoc', { fg = c.fg, bg = c.bg_float })
hl('BlinkCmpDocBorder', { fg = c.accent_dim, bg = c.bg_float })
hl('BlinkCmpLabelMatch', { fg = c.accent_bright, bold = true })
hl('BlinkCmpKindKeyword', { fg = c.purple, italic = true })
hl('BlinkCmpKindFunction', { fg = c.blue })
hl('BlinkCmpKindMethod', { fg = c.blue })
hl('BlinkCmpKindClass', { fg = c.cyan })
hl('BlinkCmpKindStruct', { fg = c.cyan })
hl('BlinkCmpKindVariable', { fg = c.fg })
hl('BlinkCmpKindField', { fg = c.sky })
hl('BlinkCmpKindConstant', { fg = c.torch })
hl('BlinkCmpKindSnippet', { fg = c.metal })

hl('TroubleNormal', { fg = c.fg, bg = c.bg_dark })
hl('TroubleNormalNC', { fg = c.fg, bg = c.bg_dark })

hl('DapBreak', { fg = c.red })
hl('DapStop', { fg = c.metal })
hl('DapStoppedLine', { bg = '#122922' })
hl('DapUIScope', { fg = c.accent, bold = true })
hl('DapUIType', { fg = c.cyan })
hl('DapUIModifiedValue', { fg = c.metal, bold = true })
hl('DapUIDecoration', { fg = c.accent })
hl('DapUIThread', { fg = c.accent })
hl('DapUIStoppedThread', { fg = c.metal, bold = true })
hl('DapUISource', { fg = c.purple })
hl('DapUILineNumber', { fg = c.accent })
hl('DapUIFloatBorder', { fg = c.accent })
hl('DapUIWatchesEmpty', { fg = c.red })
hl('DapUIWatchesValue', { fg = c.metal })
hl('DapUIWatchesError', { fg = c.red })
hl('DapUIBreakpointsPath', { fg = c.cyan })
hl('DapUIBreakpointsInfo', { fg = c.metal })
hl('DapUIBreakpointsCurrentLine', { fg = c.accent_bright, bold = true })
hl('NvimDapVirtualText', { fg = c.teal, bg = '#132022', italic = true })
hl('NvimDapVirtualTextChanged', { fg = c.metal, bg = '#122922', bold = true, italic = true })
hl('NvimDapVirtualTextError', { fg = c.red, bg = '#241416', bold = true })
hl('NvimDapVirtualTextInfo', { fg = c.info, bg = '#131E29' })

hl('IblIndent', { fg = '#1E242B' })
hl('IblScope', { fg = c.accent_dim })
hl('UfoFoldedEllipsis', { fg = c.accent, bg = c.bg_float, bold = true })

hl('DropBarMenuNormalFloat', { fg = c.fg, bg = c.bg_float })
hl('DropBarMenuHoverEntry', { bg = c.bg_visual, bold = true })
hl('DropBarMenuHoverIcon', { fg = c.accent_bright, bg = c.bg_visual })
hl('DropBarCurrentContext', { fg = c.accent, bold = true })

hl('OverseerRUNNING', { fg = c.accent, bold = true })
hl('OverseerSUCCESS', { fg = c.metal, bold = true })
hl('OverseerFAILURE', { fg = c.red, bold = true })
hl('OverseerCANCELED', { fg = c.warn })

hl('GrugFarResultsHeader', { fg = c.accent, bold = true })
hl('GrugFarResultsMatch', { fg = c.bg_dark, bg = c.accent_bright, bold = true })
hl('GrugFarResultsMatchAdded', { fg = c.metal, bg = c.diff_add, bold = true })
hl('GrugFarResultsMatchRemoved', { fg = c.red, bg = c.diff_delete, strikethrough = true })

hl('FlashLabel', { fg = c.bg_dark, bg = c.torch, bold = true })
hl('FlashMatch', { fg = c.fg, bg = c.bg_search })
hl('FlashCurrent', { fg = c.bg_dark, bg = c.accent, bold = true })
hl('FlashBackdrop', { fg = c.comment })

hl('NeotestPassed', { fg = c.metal, bold = true })
hl('NeotestFailed', { fg = c.red, bold = true })
hl('NeotestRunning', { fg = c.warn, bold = true })
hl('NeotestSkipped', { fg = c.fg_muted })
hl('NeotestFile', { fg = c.cyan, bold = true })
hl('NeotestNamespace', { fg = c.purple })
hl('NeotestFocused', { bg = c.bg_visual, bold = true })

hl('GitConflictCurrent', { bg = '#122B22' })
hl('GitConflictCurrentLabel', { fg = c.bg_dark, bg = c.metal, bold = true })
hl('GitConflictIncoming', { bg = '#132235' })
hl('GitConflictIncomingLabel', { fg = c.bg_dark, bg = c.accent, bold = true })
hl('GitConflictAncestor', { bg = '#241E12' })
hl('GitConflictAncestorLabel', { fg = c.bg_dark, bg = c.warn, bold = true })

vim.g.terminal_color_0 = '#161A1D'
vim.g.terminal_color_1 = '#F85149'
vim.g.terminal_color_2 = '#34D399'
vim.g.terminal_color_3 = '#E3B341'
vim.g.terminal_color_4 = '#38BDF8'
vim.g.terminal_color_5 = '#C594F9'
vim.g.terminal_color_6 = '#4FD1C5'
vim.g.terminal_color_7 = '#C9D1D9'
vim.g.terminal_color_8 = '#58626B'
vim.g.terminal_color_9 = '#FF7B72'
vim.g.terminal_color_10 = '#6EE7B7'
vim.g.terminal_color_11 = '#F2CC60'
vim.g.terminal_color_12 = '#7DD3FC'
vim.g.terminal_color_13 = '#D2A8FF'
vim.g.terminal_color_14 = '#5EEAD4'
vim.g.terminal_color_15 = '#FFFFFF'
