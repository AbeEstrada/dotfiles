-- Leader & autocmd group

vim.g.mapleader = " "
vim.g.maplocalleader = " "

local augroup = vim.api.nvim_create_augroup("my.config", { clear = true })


-- Options (more set by mini.basics)

vim.o.relativenumber = true
vim.o.colorcolumn    = "80,120"
vim.o.list           = true
vim.o.listchars      = "tab:▏ ,trail:·,extends:»,precedes:«"
vim.o.winborder      = "rounded"
vim.o.scrolloff      = 10
vim.o.sidescrolloff  = 10
vim.o.mousescroll    = "ver:3,hor:0"

vim.o.tabstop        = 2
vim.o.shiftwidth     = 2
vim.o.softtabstop    = -1
vim.o.expandtab      = true

vim.o.swapfile       = false
vim.o.clipboard      = "unnamedplus,unnamed"
vim.o.nrformats      = "unsigned"
vim.o.tabclose       = "uselast"
vim.o.inccommand     = "split"

vim.o.foldmethod     = "expr"
vim.o.foldexpr       = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldtext       = ""
vim.o.foldlevelstart = 99

vim.o.pumborder      = "rounded"
vim.o.pumheight      = 10
vim.o.completeopt    = "menu,menuone,popup,noselect,noinsert,fuzzy"
vim.o.wildmode       = "longest:full,full"

vim.opt.shortmess:append("I")
vim.opt.jumpoptions:append("view")
vim.opt.diffopt:append("linematch:60,hiddenoff")
vim.opt.wildoptions:append("fuzzy")
vim.opt.shada:prepend("r/tmp/,r/private/,rterm:,rhealth:")
vim.opt.wildignore:append({ "*/node_modules/*", "*/.git/*", "*/vendor/*", "*/__pycache__/*", "build/*", "*/dist/*" })

-- Restore cursor position
vim.api.nvim_create_autocmd("BufReadPost", {
  group = augroup,
  callback = function(ev)
    local ft = vim.bo[ev.buf].filetype
    if ft:match("commit") or ft:match("rebase") or vim.wo.diff then return end
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 1 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  pattern = "mail",
  callback = function() vim.opt_local.wrap = true end,
})


-- Keymaps

vim.keymap.set("n", { "<Up>", "<Down>", "<Left>", "<Right>", "ZZ", "ZQ" }, "<Nop>")
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.keymap.set("n", "d", '"_d', { desc = "Delete without yanking" })
vim.keymap.set("n", "x", '"_x', { desc = "Delete char without yanking" })
vim.keymap.set("n", "n", "nzzzv", { desc = "Next match (centered)" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "Previous match (centered)" })
vim.keymap.set("n", "U", "<C-r>", { desc = "Redo" })
vim.keymap.set("n", "<A-S-Right>", "<cmd>bnext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<A-S-Left>", "<cmd>bprevious<CR>", { desc = "Previous buffer" })
vim.keymap.set("n", "gn", "<cmd>enew<CR>", { desc = "New buffer" })
vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, { desc = "Line diagnostics" })

vim.api.nvim_create_autocmd("LspAttach", {
  group = augroup,
  callback = function(ev)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf, desc = "Go to definition" })
    vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, { buffer = ev.buf, desc = "LSP rename" })
    vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, { buffer = ev.buf, desc = "LSP code actions" })
    vim.keymap.set("n", "<leader>ti", function()
      vim.diagnostic.config({ virtual_lines = not vim.diagnostic.config().virtual_lines })
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
    end, { buffer = ev.buf, desc = "Toggle verbose diagnostics and inlay hints" })
  end,
})

-- Treesitter node selection, LSP fallback
vim.keymap.set({ "n", "x", "o" }, "<A-o>", function()
  if vim.treesitter.get_parser() then
    vim.treesitter.select("parent", vim.v.count1)
  else
    vim.lsp.buf.selection_range(vim.v.count1)
  end
end, { desc = "Expand selection" })

vim.keymap.set({ "n", "x", "o" }, "<A-i>", function()
  if vim.treesitter.get_parser() then
    vim.treesitter.select("child", vim.v.count1)
  else
    vim.lsp.buf.selection_range(-vim.v.count1)
  end
end, { desc = "Shrink selection" })

-- Completion menu navigation
vim.keymap.set("i", "<Tab>", function() return vim.fn.pumvisible() == 1 and "<C-n>" or "<Tab>" end, { expr = true })
vim.keymap.set("i", "<S-Tab>", function() return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>" end, { expr = true })
vim.keymap.set("i", "<Down>", function() return vim.fn.pumvisible() == 1 and "<C-n>" or "<Down>" end, { expr = true })
vim.keymap.set("i", "<Up>", function() return vim.fn.pumvisible() == 1 and "<C-p>" or "<Up>" end, { expr = true })
vim.keymap.set("i", "<CR>", function()
  return vim.fn.complete_info({ "selected" }).selected ~= -1 and "<C-y>" or "<CR>"
end, { expr = true, desc = "Accept completion or newline" })

vim.keymap.set("n", "<leader>tb", function()
  local opposites = {
    ["true"] = "false",
    ["false"] = "true",
    True = "False",
    False = "True",
    TRUE = "FALSE",
    FALSE = "TRUE",
    yes = "no",
    no = "yes",
    Yes = "No",
    No = "Yes",
    YES = "NO",
    NO = "YES",
    ["and"] = "or",
    ["or"] = "and",
    And = "Or",
    Or = "And",
    AND = "OR",
    OR = "AND",
    on = "off",
    off = "on",
    On = "Off",
    Off = "On",
    ON = "OFF",
    OFF = "ON",
    ["1"] = "0",
    ["0"] = "1",
  }
  local replacement = opposites[vim.fn.expand("<cword>")]
  if replacement then vim.cmd.normal({ '"_ciw' .. replacement, bang = true }) end
end, { desc = "Toggle boolean/logical word" })


-- Commands

vim.api.nvim_create_user_command("Q", "q<bang> <args>", { bang = true, nargs = "*" })
vim.api.nvim_create_user_command("W", "w<bang> <args>", { bang = true, nargs = "*", complete = "file" })
vim.api.nvim_create_user_command("Wq", "wq<bang> <args>", { bang = true, nargs = "*", complete = "file" })
vim.api.nvim_create_user_command("WQ", "wq<bang> <args>", { bang = true, nargs = "*", complete = "file" })
vim.api.nvim_create_user_command("Lang", "set filetype=<args>", { nargs = 1, complete = "filetype" })
vim.api.nvim_create_user_command("Bda", function() Snacks.bufdelete.all() end, { desc = "Delete all buffers" })
vim.api.nvim_create_user_command("Bdo", function() Snacks.bufdelete.other() end, { desc = "Delete other buffers" })
vim.api.nvim_create_user_command("CopyFilePath", function() vim.fn.setreg("+", vim.fn.expand("%:p")) end, {})

-- Pipe selection or word through sttr
vim.api.nvim_create_user_command("Sttr", function(opts)
  local text
  if opts.range > 0 then
    local lines = vim.fn.getregion(vim.fn.getpos("'<"), vim.fn.getpos("'>"), { type = vim.fn.visualmode() })
    text = table.concat(lines, "\n")
  else
    text = vim.fn.expand("<cword>")
  end
  if text == "" then return end

  local res = vim.system({ "sttr", opts.args }, { stdin = text, text = true }):wait()
  if res.code ~= 0 then
    vim.notify("sttr: " .. (res.stderr or ""), vim.log.levels.ERROR)
    return
  end
  local result = res.stdout:gsub("\n$", "")

  if opts.range > 0 then
    vim.cmd.normal({ 'gv"_c' .. result, bang = true })
  else
    vim.cmd.normal({ '"_ciw' .. result, bang = true })
  end
end, { range = true, nargs = 1, desc = "Transform text with sttr" })


-- Git changed files picker

local git_ns = vim.api.nvim_create_namespace("git_changed_files_hl")

local function git_status_hl(s)
  if s == "??" then return "DiagnosticInfo" end
  if s:find("U") or s == "AA" or s == "DD" then return "DiagnosticError" end
  if s:find("D") then return "Removed" end
  if s:sub(2, 2) ~= " " then return "Changed" end
  return "Added"
end

local function git_changed_files()
  local root = vim.fs.root(0, ".git")
  if not root then
    vim.notify("Not inside a git repository", vim.log.levels.WARN)
    return
  end

  MiniPick.builtin.cli({
    command = { "git", "-c", "core.quotePath=false", "-c", "color.status=false", "status", "-s", "-uall" },
    spawn_opts = { cwd = root },
    postprocess = function(lines)
      local items = {}
      for _, line in ipairs(lines) do
        if #line > 3 then
          local status, path = line:sub(1, 2), line:sub(4)
          if status:find("[RC]") then path = path:match(" %-> (.+)$") or path end
          path = path:gsub('^"(.*)"$', "%1")
          table.insert(items, { text = path, path = root .. "/" .. path, hl = git_status_hl(status) })
        end
      end
      return items
    end,
  }, {
    source = {
      name = "Git Changed Files",
      cwd = root,
      show = function(buf, items, query)
        MiniPick.default_show(buf, items, query, { show_icons = true })
        vim.api.nvim_buf_clear_namespace(buf, git_ns, 0, -1)
        for i, item in ipairs(items) do
          local line = vim.api.nvim_buf_get_lines(buf, i - 1, i, false)[1]
          if line then
            vim.api.nvim_buf_set_extmark(buf, git_ns, i - 1, 0, { end_col = #line, hl_group = item.hl, priority = 199 })
          end
        end
      end,
    },
  })
end


-- Pickers

vim.keymap.set("n", "<leader>e", function() MiniFiles.open(vim.api.nvim_buf_get_name(0), false) end,
  { desc = "File explorer" })
vim.keymap.set("n", "<leader>/", function() MiniPick.builtin.grep_live() end, { desc = "Grep" })
vim.keymap.set("n", "<leader>fb", function() MiniPick.builtin.buffers() end, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fe", function() MiniExtra.pickers.explorer() end, { desc = "File explorer (picker)" })
vim.keymap.set("n", "<leader>ff", function() MiniPick.builtin.files() end, { desc = "Find files" })
vim.keymap.set("n", "<leader>fF", function()
  MiniPick.builtin.files(nil, { source = { cwd = vim.fn.expand("%:p:h") } })
end, { desc = "Find files (buffer dir)" })
vim.keymap.set("n", "<leader>fg", git_changed_files, { desc = "Changed git files" })
vim.keymap.set("n", "<leader>fm", function() MiniExtra.pickers.marks({ scope = "buf" }) end, { desc = "Marks" })
vim.keymap.set("n", "<leader>fd", function() MiniExtra.pickers.diagnostic({ scope = "current" }) end,
  { desc = "Diagnostics (buffer)" })
vim.keymap.set("n", "<leader>fD", function() MiniExtra.pickers.diagnostic() end, { desc = "Diagnostics" })
vim.keymap.set("n", "<leader>fu", function() Snacks.picker.undo() end, { desc = "Undo history" })
vim.keymap.set("n", "<leader>gb", function() MiniExtra.pickers.git_branches() end, { desc = "Git branches" })
vim.keymap.set("n", "<leader>gd", function() MiniExtra.pickers.git_hunks() end, { desc = "Git hunks" })
vim.keymap.set("n", "<leader>sr", function() MiniExtra.pickers.lsp({ scope = "references" }) end,
  { desc = "LSP references" })
vim.keymap.set("n", "<leader>ss", function() MiniExtra.pickers.lsp({ scope = "document_symbol" }) end,
  { desc = "LSP symbols" })
vim.keymap.set("n", "<leader>sk", function() MiniExtra.pickers.keymaps() end, { desc = "Keymaps" })
vim.keymap.set("n", "<leader>rf", function() Snacks.rename.rename_file() end, { desc = "Rename file" })
vim.keymap.set("n", "<leader>zz", function() Snacks.zen() end, { desc = "Zen mode" })


-- Plugins

require("vim._core.ui2").enable({})

vim.pack.add({
  "https://github.com/folke/tokyonight.nvim",
  "https://github.com/folke/snacks.nvim",
  "https://github.com/nvim-mini/mini.nvim",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/nvim-treesitter/nvim-treesitter-context",
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/stevearc/conform.nvim",
  "https://github.com/OXY2DEV/markview.nvim",
  "https://github.com/windwp/nvim-ts-autotag",
  "https://github.com/mechatroner/rainbow_csv",
})
vim.cmd.packadd("matchit")
vim.cmd.packadd("nvim.difftool")

require("tokyonight").setup({
  transparent  = true,
  dim_inactive = true,
  styles       = { floats = "transparent", sidebars = "transparent", comments = { italic = true } },
})
local colors = require("tokyonight.colors").setup()
vim.cmd.colorscheme("tokyonight")

require("mini.basics").setup()

require("snacks").setup({
  bigfile   = { enabled = true },
  bufdelete = { enabled = true },
  image     = { enabled = true, doc = { enabled = false } },
  input     = { enabled = true },
  scope     = { enabled = true },
  scroll    = { enabled = true },
  quickfile = { enabled = true },
  indent    = { enabled = true, animate = { enabled = false }, indent = { char = "┊" }, scope = { char = "┊" } },
  picker    = {
    enabled  = true,
    on_show  = function() vim.b.minicompletion_disable = true end,
    on_close = function() vim.b.minicompletion_disable = false end,
  },
})


-- Treesitter

require("nvim-treesitter").install({
  "astro", "css", "diff", "html", "javascript", "json5", "lua", "regex", "ssh_config",
  "toml", "typst", "typescript", "tsx", "xml", "yaml",
  "git_config", "git_rebase", "gitattributes", "gitcommit", "gitignore",
  "go", "gomod", "gowork", "gosum",
  "markdown", "markdown_inline",
  "python", "requirements",
})
require("treesitter-context").setup()

-- Start highlighting per buffer; CSV is left to rainbow_csv
vim.api.nvim_create_autocmd("FileType", {
  group = augroup,
  callback = function(ev)
    local ft = vim.bo[ev.buf].filetype
    if ft == "csv" or ft == "tsv" then return end
    if pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})


-- Statusline & tabline

for name, hl in pairs({
  StatuslineFile            = { fg = colors.fg, bg = colors.bg_highlight },
  StatuslineBranch          = { fg = colors.blue, bg = colors.bg_highlight },
  StatuslineDiffAdd         = { fg = colors.git.add, bg = colors.bg_highlight },
  StatuslineDiffChange      = { fg = colors.git.change, bg = colors.bg_highlight },
  StatuslineDiffDelete      = { fg = colors.git.delete, bg = colors.bg_highlight },
  StatuslineDiagError       = { fg = colors.error, bg = colors.bg_highlight },
  StatuslineDiagWarn        = { fg = colors.warning, bg = colors.bg_highlight },
  StatuslineDiagInfo        = { fg = colors.info, bg = colors.bg_highlight },
  StatuslineDiagHint        = { fg = colors.hint, bg = colors.bg_highlight },
  StatuslineProgressNormal  = { fg = colors.blue, bg = colors.fg_gutter },
  StatuslineProgressInsert  = { fg = colors.green, bg = colors.fg_gutter },
  StatuslineProgressVisual  = { fg = colors.magenta, bg = colors.fg_gutter },
  StatuslineProgressReplace = { fg = colors.red, bg = colors.fg_gutter },
  StatuslineProgressCommand = { fg = colors.yellow, bg = colors.fg_gutter },
  StatuslineProgressOther   = { fg = colors.teal, bg = colors.fg_gutter },
}) do
  vim.api.nvim_set_hl(0, name, hl)
end

local progress_hls = {
  MiniStatuslineModeNormal  = "StatuslineProgressNormal",
  MiniStatuslineModeInsert  = "StatuslineProgressInsert",
  MiniStatuslineModeVisual  = "StatuslineProgressVisual",
  MiniStatuslineModeReplace = "StatuslineProgressReplace",
  MiniStatuslineModeCommand = "StatuslineProgressCommand",
  MiniStatuslineModeOther   = "StatuslineProgressOther",
}

local function statusline_diff()
  if MiniStatusline.is_truncated(75) then return "" end
  local summary = vim.b.minidiff_summary
  if not summary then return "" end
  local parts = {}
  if (summary.add or 0) > 0 then table.insert(parts, "%#StatuslineDiffAdd#+" .. summary.add) end
  if (summary.change or 0) > 0 then table.insert(parts, "%#StatuslineDiffChange#~" .. summary.change) end
  if (summary.delete or 0) > 0 then table.insert(parts, "%#StatuslineDiffDelete#-" .. summary.delete) end
  return table.concat(parts, " ")
end

local function statusline_diagnostics()
  if MiniStatusline.is_truncated(75) or not vim.diagnostic.is_enabled({ bufnr = 0 }) then return "" end
  local counts = vim.diagnostic.count(0)
  local parts = {}
  for _, item in ipairs({
    { vim.diagnostic.severity.ERROR, "StatuslineDiagError", "E:" },
    { vim.diagnostic.severity.WARN,  "StatuslineDiagWarn",  "W:" },
    { vim.diagnostic.severity.INFO,  "StatuslineDiagInfo",  "I:" },
    { vim.diagnostic.severity.HINT,  "StatuslineDiagHint",  "H:" },
  }) do
    local n = counts[item[1]]
    if n and n > 0 then table.insert(parts, "%#" .. item[2] .. "#" .. item[3] .. n) end
  end
  return table.concat(parts, " ")
end

local function statusline_fileinfo()
  if MiniStatusline.is_truncated(80) then return "" end
  local width = vim.bo.shiftwidth > 0 and vim.bo.shiftwidth or vim.bo.tabstop
  local items = {
    (vim.bo.expandtab and "spaces:" or "tabs:") .. width,
    vim.bo.fileencoding ~= "" and vim.bo.fileencoding or vim.o.encoding,
    vim.bo.fileformat,
    vim.bo.filetype,
  }
  return table.concat(vim.tbl_filter(function(s) return s ~= "" end, items), "  ")
end

require("mini.statusline").setup({
  use_icons = false,
  content = {
    active = function()
      local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 75 })
      local filename = vim.bo.buftype == "terminal" and "%t" or "%f"
      local branch = not MiniStatusline.is_truncated(40) and vim.b.minigit_summary_string or ""
      local diff = statusline_diff()
      local diagnostics = statusline_diagnostics()
      local fileinfo = statusline_fileinfo()
      local progress_hl = progress_hls[mode_hl] or "StatuslineProgressOther"

      local groups = {
        { hl = mode_hl, strings = { mode:upper() } },
        "%<",
        { hl = "StatuslineFile", strings = { filename } },
      }
      if branch ~= "" then table.insert(groups, { hl = "StatuslineBranch", strings = { branch:gsub("%%", "%%%%") } }) end
      if diff ~= "" then table.insert(groups, { hl = "StatuslineFile", strings = { diff } }) end
      if diagnostics ~= "" then table.insert(groups, { hl = "StatuslineFile", strings = { diagnostics } }) end
      vim.list_extend(groups, {
        { hl = "MiniStatuslineFilename", strings = { "" } },
        "%=",
        { hl = "MiniStatuslineFilename", strings = { fileinfo } },
        { hl = progress_hl, strings = { "%P" } },
        { hl = mode_hl, strings = { "%3l:%-2v" } },
        { hl = "StatuslineFile", strings = { "%L" } },
      })
      return MiniStatusline.combine_groups(groups)
    end,
    inactive = function()
      return MiniStatusline.combine_groups({
        { hl = "MiniStatuslineInactive", strings = { "%f" } },
        "%=",
        { hl = "MiniStatuslineInactive", strings = { "%3l:%-2v" } },
      })
    end,
  },
})

vim.api.nvim_set_hl(0, "MiniTablineCurrent", { fg = colors.magenta })
require("mini.tabline").setup({
  show_icons = false,
  format = function(buf, label)
    return MiniTabline.default_format(buf, label) .. (vim.bo[buf].modified and "● " or "")
  end,
})


-- LSP

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime   = { version = "LuaJIT" },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
    },
  },
})
vim.lsp.enable({
  "astro", "biome", "cssls", "eslint", "gopls", "html", "jsonls", "lua_ls",
  "markdown_oxide", "pylsp", "ruff", "tailwindcss", "taplo", "ts_ls",
})
vim.lsp.document_color.enable(true, nil, { style = "virtual" })

vim.api.nvim_create_user_command("LspRestart", "lsp restart", { desc = "Restart LSP" })
vim.api.nvim_create_user_command("LspInfo", "checkhealth vim.lsp", { desc = "LSP info" })
vim.api.nvim_create_user_command("LspLog", function() vim.cmd.edit(vim.lsp.log.get_filename()) end, { desc = "LSP log" })
vim.api.nvim_create_user_command("LspStatus", function()
  local names = vim.tbl_map(function(client) return client.name end, vim.lsp.get_clients({ bufnr = 0 }))
  if #names == 0 then
    print("No active LSP")
  else
    print("LSP: " .. table.concat(names, " "))
  end
end, {})


-- Formatting

require("conform").setup({
  formatters_by_ft = {
    css             = { "prettier" },
    markdown        = { "prettier" },
    json            = { "biome", "prettier", stop_after_first = true },
    javascript      = { "biome", "prettier", stop_after_first = true },
    typescript      = { "biome", "prettier", stop_after_first = true },
    javascriptreact = { "biome", "prettier", stop_after_first = true },
    typescriptreact = { "biome", "prettier", stop_after_first = true },
    go              = { "goimports", "gofmt" },
    swift           = { "swift_format" },
    toml            = { "taplo" },
    xml             = { "xmllint" },
  },
  default_format_opts = { lsp_format = "fallback" },
  format_on_save = function(buf)
    if vim.g.disable_autoformat or vim.b[buf].disable_autoformat then return end
    if vim.tbl_contains({ "sql", "yaml" }, vim.bo[buf].filetype) then return end
    if vim.api.nvim_buf_get_name(buf):match("/node_modules/") then return end
    return { timeout_ms = 500 }
  end,
})

vim.api.nvim_create_user_command("Format", function(opts)
  require("conform").format({ formatters = #opts.fargs > 0 and opts.fargs or nil })
end, {
  nargs = "*",
  desc = "Format buffer (optionally with named formatters)",
  complete = function()
    return vim.tbl_map(function(formatter) return formatter.name end, require("conform").list_formatters())
  end,
})
vim.api.nvim_create_user_command("FormatDisable", function(opts)
  if opts.bang then
    vim.b.disable_autoformat = true
  else
    vim.g.disable_autoformat = true
  end
end, { bang = true, desc = "Disable autoformat on save (! for buffer only)" })
vim.api.nvim_create_user_command("FormatEnable", function()
  vim.b.disable_autoformat = false
  vim.g.disable_autoformat = false
end, { desc = "Enable autoformat on save" })
vim.keymap.set("n", "\\f", function()
  if vim.g.disable_autoformat or vim.b.disable_autoformat then
    vim.cmd("FormatEnable")
    print("  autoformat")
  else
    vim.cmd("FormatDisable")
    print("noautoformat")
  end
end, { desc = "Toggle autoformat on save" })


-- mini.nvim

require("mini.move").setup()
require("mini.jump").setup()
require("mini.pick").setup()
require("mini.extra").setup()
require("mini.align").setup()
require("mini.jump2d").setup()
require("mini.surround").setup()
require("mini.operators").setup()
require("mini.splitjoin").setup()
require("mini.trailspace").setup()
require("mini.files").setup({ windows = { preview = true, width_preview = 50 } })
require("mini.git").setup()
require("mini.diff").setup({ view = { style = "sign", signs = { add = "▎", change = "▎", delete = "" } } })
require("mini.completion").setup({ window = { info = { border = "rounded" }, signature = { border = "rounded" } } })

-- Custom

pcall(function() require("mini_preview").setup() end)
pcall(function() require("mc_paste").setup() end)

-- Trim trailing whitespace on save
vim.api.nvim_create_autocmd("BufWritePre", {
  group = augroup,
  callback = function(ev) vim.api.nvim_buf_call(ev.buf, MiniTrailspace.trim) end,
})

vim.api.nvim_set_hl(0, "MiniHipatternsFixme", { fg = colors.black, bg = colors.red, bold = true })
vim.api.nvim_set_hl(0, "MiniHipatternsHack", { fg = colors.black, bg = colors.orange, bold = true })
vim.api.nvim_set_hl(0, "MiniHipatternsTodo", { fg = colors.black, bg = colors.blue, bold = true })
vim.api.nvim_set_hl(0, "MiniHipatternsNote", { fg = colors.black, bg = colors.teal, bold = true })
require("mini.hipatterns").setup({
  highlighters = {
    fixme     = { pattern = "%f[%w]()FIXME()%f[%W]", group = "MiniHipatternsFixme" },
    hack      = { pattern = "%f[%w]()HACK()%f[%W]", group = "MiniHipatternsHack" },
    todo      = { pattern = "%f[%w]()TODO()%f[%W]", group = "MiniHipatternsTodo" },
    note      = { pattern = "%f[%w]()NOTE()%f[%W]", group = "MiniHipatternsNote" },
    hex_color = require("mini.hipatterns").gen_highlighter.hex_color(),
  },
})


-- Other

require("markview").setup({ preview = { enable = false } })
require("nvim-ts-autotag").setup()
