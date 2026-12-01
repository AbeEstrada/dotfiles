vim.g.mapleader      = vim.keycode("<space>")
vim.g.maplocalleader = vim.keycode("<space>")

local augroup        = vim.api.nvim_create_augroup("my.config", { clear = true })

--- @param events string|string[]
--- @param opts vim.api.keyset.create_autocmd?
--- @param fn fun(ev: vim.api.keyset.create_autocmd.callback_args)
local function nvim_on(events, opts, fn)
  opts = opts or {}
  opts.group = augroup
  opts.callback = fn
  vim.api.nvim_create_autocmd(events, opts)
end

vim.opt.shortmess:append("I")       -- Do not show intro
vim.opt.number         = true       -- Show line numbers
vim.opt.relativenumber = true       -- Show relative numbers
vim.opt.cursorline     = true       -- Enable cursor line highlighting
vim.opt.title          = false      -- Don't update the terminal title
vim.opt.signcolumn     = "yes"      -- Always show sign column (for diagnostics, git, etc.)
vim.opt.colorcolumn    = "80,120"   -- Show vertical guidelines
vim.opt.fileformats    = "unix,dos" -- Support line endings
vim.opt.list           = true       -- Show invisible characters
vim.opt.listchars      = {          -- Define how invisible chars are displayed
  tab = "▏ ",
  trail = "·",
  extends = "»",
  precedes = "«",
}
vim.opt.fillchars:append({ eob = " " })                    -- Hide "~" past end of buffer
vim.opt.scrolloff     = 10                                 -- Lines above/below cursor
vim.opt.sidescrolloff = 10                                 -- Columns left/right of cursor
vim.opt.mousescroll   = "ver:3,hor:0"                      -- Disable horizontal scrolling with a trackpad

vim.opt.tabstop       = 2                                  -- Number of spaces a tab counts for
vim.opt.shiftwidth    = 2                                  -- Number of spaces to use for autoindent
vim.opt.softtabstop   = -1                                 -- Insert/delete spaces per 'shiftwidth'
vim.opt.expandtab     = true                               -- Convert tabs to spaces
vim.opt.autoindent    = true                               -- Copy indent from current line when starting new line

vim.opt.swapfile      = false                              -- Disable swapfiles
vim.opt.undofile      = true                               -- Save undo history to file for persistence
vim.opt.linebreak     = true                               -- Wrap lines at 'breakat' characters
vim.opt.clipboard     = "unnamedplus,unnamed"              -- Use system clipboard by default
vim.opt.backspace     = "indent,eol,start"                 -- Better backspace behavior
vim.o.nrformats       = "unsigned"                         -- Recognize numbers as unsigned
vim.opt.jumpoptions:append("view")                         -- Restore view when jumping back
vim.opt.tabclose = "uselast"                               -- Go to last used tab on close
vim.opt.shada:prepend("r/tmp/,r/private/,rterm:,rhealth:") -- Keep temp files out of oldfiles
vim.opt.diffopt:append("linematch:60,hiddenoff")

vim.opt.hlsearch       = true      -- Highlight search matches
vim.opt.ignorecase     = true      -- Case-insensitive search
vim.opt.smartcase      = true      -- ...unless the pattern has uppercase
vim.opt.inccommand     = "split"   -- Show substitution preview in split

vim.opt.termguicolors  = true      -- Enable 24-bit RGB colors
vim.opt.showmode       = false     -- Don't show mode indicator (handled by statusline)
vim.opt.winborder      = "rounded" -- Use rounded window borders

vim.opt.foldmethod     = "expr"    -- Use expression-based folding
vim.opt.foldtext       = ""        -- Use default fold text
vim.opt.foldlevelstart = 99        -- Start with all folds open

vim.opt.pumborder      = "rounded" -- Popup menu (pum) border style
vim.opt.pumheight      = 10        -- Max number of items in the popup menu
vim.opt.completeopt    = "menu,menuone,popup,noselect,noinsert,fuzzy"
vim.opt.wildmenu       = true
vim.opt.wildmode       = "longest:full,full"
vim.opt.wildoptions:append("fuzzy")
vim.opt.wildignore = vim.opt.wildignore +
    { "*/node_modules/*", "*/.git/*", "*/vendor/*", "*/__pycache__/*", "build/*", "*/dist/*" }

vim.opt.autoread   = true                                      -- Reload files automatically
vim.opt.updatetime = 1000                                      -- Set CursorHold delay
nvim_on({ "FocusGained", "BufEnter", "CursorHold" }, nil, function()
  if vim.fn.getcmdwintype() == "" then vim.cmd.checktime() end -- Trigger a file check (not in cmdwin)
end)

-- Restore cursor position (:h restore-cursor)
nvim_on("BufReadPost", nil, function(ev)
  local ft = vim.bo[ev.buf].filetype
  if ft:match("commit") or ft:match("rebase") or vim.wo.diff then return end
  local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
  if mark[1] > 1 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
    pcall(vim.api.nvim_win_set_cursor, 0, mark)
  end
end)


-- Keys

vim.keymap.set("n", "<up>", "<Nop>", { silent = true })
vim.keymap.set("n", "<down>", "<Nop>", { silent = true })
vim.keymap.set("n", "<left>", "<Nop>", { silent = true })
vim.keymap.set("n", "<right>", "<Nop>", { silent = true })
vim.keymap.set("n", "ZZ", "<Nop>", { silent = true })
vim.keymap.set("n", "ZQ", "<Nop>", { silent = true })
vim.keymap.set("n", "<Esc>", function()
  vim.cmd("nohlsearch")
end)

vim.keymap.set("n", "d", '"_d', { silent = true, desc = "Delete text without yanking" })
vim.keymap.set("n", "x", '"_x', { silent = true, desc = "Delete character without yanking" })
vim.keymap.set("n", "n", "nzzzv", { silent = true, desc = "Next search result (centered)" })
vim.keymap.set("n", "N", "Nzzzv", { silent = true, desc = "Previous search result (centered)" })
vim.keymap.set("n", "U", "<C-r>", { silent = true, desc = "Redo" })
vim.keymap.set("n", "<A-S-Right>", ":bnext<CR>", { silent = true, desc = "Next buffer" })
vim.keymap.set("n", "<A-S-Left>", ":bprevious<CR>", { silent = true, desc = "Previous buffer" })
vim.keymap.set("n", "gn", "<cmd>enew<CR>", { desc = "New buffer" })
-- vim.keymap.set("n", "gy", ":%y<CR>", { desc = "Yank entire buffer" })
-- vim.keymap.set("n", "vy", "ggVG", { desc = "Select entire buffer" })
vim.keymap.set("n", "<leader>d", vim.diagnostic.open_float, { desc = "LSP Line Diagnostics" })
nvim_on("LspAttach", nil, function(ev)
  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
  end
  map("gd", vim.lsp.buf.definition, "Go to definition")
  map("<leader>rn", vim.lsp.buf.rename, "LSP Rename")
  map("<leader>ca", vim.lsp.buf.code_action, "LSP Code actions")
  map("<leader>ti", function()
    vim.diagnostic.config({ virtual_lines = not vim.diagnostic.config().virtual_lines })
    vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
  end, "Toggle verbose diagnostics and inlay hints")
end)

vim.keymap.set("n", "<leader>e", function() MiniFiles.open(vim.api.nvim_buf_get_name(0), false) end,
  { desc = "File Explorer" })
vim.keymap.set("n", "<leader>/", function() MiniPick.builtin.grep_live() end, { desc = "Grep" })
vim.keymap.set("n", "<leader>fb", function() MiniPick.builtin.buffers() end, { desc = "Buffers" })
vim.keymap.set("n", "<leader>fe", function() MiniExtra.pickers.explorer() end, { desc = "File Explorer" })
vim.keymap.set("n", "<leader>ff", function() MiniPick.builtin.files() end, { desc = "Find Files" })
vim.keymap.set("n", "<leader>fm", function() MiniExtra.pickers.marks({ scope = "buf" }) end, { desc = "Marks" })
vim.keymap.set("n", "<leader>fF",
  function() MiniPick.builtin.files(nil, { source = { cwd = vim.fn.expand("%:p:h") } }) end,
  { desc = "Find Files (Buffer Dir)" })
vim.keymap.set("n", "<leader>fd", function() MiniExtra.pickers.diagnostic({ scope = "current" }) end,
  { desc = "Diagnostics (Buffer)" })
vim.keymap.set("n", "<leader>fD", function() MiniExtra.pickers.diagnostic() end, { desc = "Diagnostics" })
vim.keymap.set("n", "<leader>fu", function() Snacks.picker.undo() end, { desc = "Undo History" })
-- vim.keymap.set("n", "<leader>fg", function() MiniExtra.pickers.git_files({ scope = "modified" }) end, { desc = "Find Git Files (modified)" })
vim.keymap.set("n", "<leader>gb", function() MiniExtra.pickers.git_branches() end, { desc = "Git Branches" })
vim.keymap.set("n", "<leader>gd", function() MiniExtra.pickers.git_hunks() end, { desc = "Git Diff (Hunks)" })
vim.keymap.set("n", "<leader>sr", function() MiniExtra.pickers.lsp({ scope = "references" }) end,
  { desc = "LSP References" })
vim.keymap.set("n", "<leader>ss", function() MiniExtra.pickers.lsp({ scope = "document_symbol" }) end,
  { desc = "LSP Symbols" })
vim.keymap.set("n", "<leader>sk", function() MiniExtra.pickers.keymaps() end, { desc = "Keymaps" })
vim.keymap.set("n", "<leader>rf", function() Snacks.rename.rename_file() end, { desc = "Rename File" })
vim.keymap.set("n", "<leader>zz", function() Snacks.zen() end, { desc = "Toggle Zen Mode" })

vim.keymap.set({ "n", "x", "o" }, "<A-o>", function()
  if vim.treesitter.get_parser() then
    vim.treesitter.select("parent", vim.v.count1)
  else
    vim.lsp.buf.selection_range(vim.v.count1)
  end
end, { desc = "Select parent treesitter node or outer incremental lsp selections" })

vim.keymap.set({ "n", "x", "o" }, "<A-i>", function()
  if vim.treesitter.get_parser() then
    vim.treesitter.select("child", vim.v.count1)
  else
    vim.lsp.buf.selection_range(-vim.v.count1)
  end
end, { desc = "Select child treesitter node or inner incremental lsp selections" })

for lhs, pum_key in pairs({ ["<Tab>"] = "<C-n>", ["<S-Tab>"] = "<C-p>", ["<Down>"] = "<C-n>", ["<Up>"] = "<C-p>" }) do
  vim.keymap.set("i", lhs, function()
    return vim.fn.pumvisible() == 1 and pum_key or lhs
  end, { expr = true })
end

vim.keymap.set("i", "<CR>", function()
  return vim.fn.complete_info({ "selected" }).selected ~= -1 and "<C-y>" or "<CR>"
end, { expr = true, desc = "Accept completion or newline" })

vim.keymap.set("n", "<leader>tb", function()
  local t = {
    ["true"] = "false",
    ["false"] = "true",
    ["True"] = "False",
    ["False"] = "True",
    ["TRUE"] = "FALSE",
    ["FALSE"] = "TRUE",
    ["1"] = "0",
    ["0"] = "1",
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
    OFF = "ON"
  }
  local w = vim.fn.expand("<cword>")
  local r = t[w]
  if r then vim.cmd.normal({ '"_ciw' .. r, bang = true }) end
end, { desc = "Toggle boolean/logical word under cursor" })

vim.api.nvim_create_user_command("Q", "q", { bang = true, nargs = "*" })
vim.api.nvim_create_user_command("W", "w", { bang = true, nargs = "*" })
vim.api.nvim_create_user_command("Wq", "wq", { bang = true, nargs = "*" })
vim.api.nvim_create_user_command("WQ", "wq", { bang = true, nargs = "*" })
vim.api.nvim_create_user_command("Lang", "set filetype=<args>", { nargs = 1 })
vim.api.nvim_create_user_command("Bda", function() require("snacks").bufdelete.all() end, { desc = "Delete all buffers" })
vim.api.nvim_create_user_command("Bdo", function() require("snacks").bufdelete.other() end,
  { desc = "Delete all buffers except the current one" })
vim.api.nvim_create_user_command("CopyFilePath", function()
  vim.fn.setreg("+", vim.fn.expand("%:p"))
end, {})
vim.api.nvim_create_user_command("Sttr", function(opts)
  local transformation = opts.args
  local text

  if opts.range > 0 then
    local saved = vim.fn.getreginfo("z")
    vim.cmd.normal({ 'gv"zy', bang = true }) -- Yank to "z so the clipboard is untouched
    text = vim.fn.getreg("z")
    vim.fn.setreg("z", saved)
  else
    text = vim.fn.expand("<cword>")
    if text == "" then return end
  end

  local res = vim.system({ "sttr", transformation }, { stdin = text, text = true }):wait()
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
end, {
  range = true,
  nargs = 1,
  desc = "Transform text using abhimanyu003/sttr"
})

-- Git files
local ns_id = vim.api.nvim_create_namespace('git_changed_files_hl')

local function get_status_hl(status)
  if status == '??' then return 'DiagnosticInfo' end
  local staged, unstaged = status:sub(1, 1), status:sub(2, 2)
  if staged == 'U' or unstaged == 'U' or status == 'AA' or status == 'DD' then
    return 'DiagnosticError'
  end
  if staged == 'D' or unstaged == 'D' then return 'Removed' end
  if unstaged ~= ' ' then return 'Changed' end
  return 'Added'
end

local function parse_status_line(line)
  local status, rest = line:sub(1, 2), line:sub(4)
  if status:find('[RC]') then rest = rest:match(' %-> (.+)$') or rest end
  local path = rest:gsub('^"(.*)"$', '%1')
  return status, path
end

local git_changed_files = function()
  local root = vim.fn.systemlist({ 'git', 'rev-parse', '--show-toplevel' })[1]
  if vim.v.shell_error ~= 0 or root == nil then
    vim.notify('Not inside a git repository', vim.log.levels.WARN)
    return
  end

  MiniPick.builtin.cli({
    command = { 'git', '-c', 'core.quotePath=false', 'status', '--porcelain', '-uall' },
    spawn_opts = { cwd = root },
    postprocess = function(lines)
      local items = {}
      for _, line in ipairs(lines) do
        if #line > 3 then
          local status, path = parse_status_line(line)
          table.insert(items, {
            text = path,
            path = root .. '/' .. path,
            hl = get_status_hl(status),
          })
        end
      end
      return items
    end,
  }, {
    source = {
      name = 'Git Changed Files',
      cwd = root,
      show = function(buf_id, items, query)
        MiniPick.default_show(buf_id, items, query, { show_icons = true })
        vim.api.nvim_buf_clear_namespace(buf_id, ns_id, 0, -1)
        local lines = vim.api.nvim_buf_get_lines(buf_id, 0, -1, false)
        for i, item in ipairs(items) do
          if lines[i] then
            vim.api.nvim_buf_set_extmark(buf_id, ns_id, i - 1, 0, {
              end_col = #lines[i],
              hl_group = item.hl,
              priority = 199,
            })
          end
        end
      end,
    },
  })
end

vim.keymap.set('n', '<leader>fg', git_changed_files, { desc = 'Find changed git files' })

-- Plugins

require("vim._core.ui2").enable({})

vim.pack.add({
  { src = "https://github.com/folke/tokyonight.nvim" },
  { src = "https://github.com/folke/snacks.nvim" },
  { src = "https://github.com/nvim-mini/mini.nvim" },
  { src = "https://github.com/nvim-lualine/lualine.nvim" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter",        version = "main" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter-context" },
  { src = "https://github.com/neovim/nvim-lspconfig" },
  { src = "https://github.com/stevearc/conform.nvim" },
  { src = "https://github.com/OXY2DEV/markview.nvim" },
  { src = "https://github.com/windwp/nvim-ts-autotag" },
  { src = "https://github.com/mechatroner/rainbow_csv" },
})

vim.cmd.packadd("matchit")
vim.cmd.packadd("nvim.difftool")

vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

require("tokyonight").setup {
  transparent  = true,
  dim_inactive = true,
  lualine_bold = true,
  styles       = {
    floats   = "transparent",
    sidebars = "transparent",
    comments = { italic = true },
  },
}
local colors = require("tokyonight.colors").setup()
vim.cmd.colorscheme "tokyonight"

require("mini.basics").setup()

require("snacks").setup {
  bigfile   = { enabled = true },
  bufdelete = { enabled = true },
  image     = { enabled = true, doc = { enabled = false } },
  input     = { enabled = true },
  scope     = { enabled = true },
  scroll    = { enabled = true },
  quickfile = { enabled = true },
  indent    = {
    enabled = true,
    animate = { enabled = false },
    indent  = { char = "┊" },
    scope   = { char = "┊" },
  },
  picker    = {
    enabled  = true,
    on_show  = function() vim.b.minicompletion_disable = true end,
    on_close = function() vim.b.minicompletion_disable = false end,
    sources  = {
      grep     = { exclude = { "node_modules" } },
      files    = { exclude = { "node_modules" } },
      explorer = { exclude = { "node_modules" } },
    },
  },
}

local ts_parsers = {
  "astro",
  "css",
  "csv",
  "diff",
  "git_config", "git_rebase", "gitattributes", "gitcommit", "gitignore",
  "go", "gomod", "gowork", "gosum",
  "html",
  "javascript",
  "json5",
  "lua",
  "markdown", "markdown_inline",
  "python", "requirements",
  "regex",
  "ssh_config",
  "toml",
  "typst",
  "typescript", "tsx",
  "xml",
  "yaml",
}

local nts = require("nvim-treesitter")
nts.install(ts_parsers)

require("treesitter-context").setup { enable = true }

-- nvim-treesitter (main) doesn't enable highlighting/indent/folds; do it per buffer
nvim_on("FileType", nil, function(ev)
  local ft = vim.bo[ev.buf].filetype
  if ft == "csv" or ft == "tsv" then return end -- let rainbow_csv handle it
  if not pcall(vim.treesitter.start, ev.buf) then return end
  vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  vim.wo[0][0].foldexpr     = "v:lua.vim.treesitter.foldexpr()"
end)

-- rainbow_csv
nvim_on("FileType", { pattern = { "csv", "tsv", "csv_*", "rfc_*" } }, function(ev)
  vim.schedule(function()
    if not vim.api.nvim_buf_is_valid(ev.buf) then return end
    vim.treesitter.stop(ev.buf)
    vim.bo[ev.buf].syntax = vim.bo[ev.buf].filetype
  end)
end)

nvim_on("FileType", { pattern = "mail" }, function()
  vim.opt_local.wrap      = true
  vim.opt_local.linebreak = true
end)

require("lualine").setup {
  options = {
    icons_enabled        = false,
    section_separators   = "",
    component_separators = "",
  },
  sections = {
    lualine_b = {},
    lualine_c = {
      {
        function()
          return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":~:.")
        end,
        color = { fg = colors.fg, bg = colors.bg_highlight },
      },
      {
        "branch",
        icons_enabled = true,
        icon = { "", color = { fg = colors.fg } },
        color = { fg = colors.blue, bg = colors.bg_highlight },
      },
      {
        "diff",
        color = { bg = colors.bg_highlight },
      },
      {
        "diagnostics",
        color = { bg = colors.bg_highlight },
      },
    },
    lualine_x = {
      {
        function()
          local t = vim.bo.expandtab and "spaces" or "tabs"
          local w = vim.bo.shiftwidth > 0 and vim.bo.shiftwidth or vim.bo.tabstop
          return t .. ":" .. w
        end,
        color = { fg = colors.white },
      },
      "encoding", "fileformat", "filetype",
    },
    lualine_z = {
      "location",
      {
        function()
          return vim.api.nvim_buf_line_count(0)
        end,
        color = { fg = colors.fg, bg = colors.bg_highlight },
      },
    },
  },
}

vim.api.nvim_set_hl(0, "MiniTablineCurrent", { bold = true })
require("mini.tabline").setup {
  show_icons = false,
  format = function(buf_id, label)
    local suffix = vim.bo[buf_id].modified and "● " or ""
    return MiniTabline.default_format(buf_id, label) .. suffix
  end,
}

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime   = { version = "LuaJIT" },
      workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
    },
  },
})
vim.lsp.enable({
  "astro",
  "biome",
  "cssls",
  "eslint",
  "gopls",
  "html",
  "jsonls",
  "lua_ls",
  "markdown_oxide",
  "pylsp",
  "ruff",
  "tailwindcss",
  "taplo",
  "ts_ls",
})
vim.lsp.document_color.enable(true, nil, { style = "virtual" })
vim.api.nvim_create_user_command("LspRestart", function() vim.cmd("lsp restart") end, { desc = "Restart LSP" })
vim.api.nvim_create_user_command("LspInfo", function() vim.cmd("checkhealth vim.lsp") end, { desc = "Show LSP Info" })
vim.api.nvim_create_user_command("LspStatus", function()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  if next(clients) == nil then
    print("No active LSP")
    return
  end
  local names = {}
  for _, client in ipairs(clients) do
    table.insert(names, client.name)
  end
  print("LSP: " .. table.concat(names, " "))
end, {})
vim.api.nvim_create_user_command("LspLog", function(_)
  local log_path = vim.lsp.log.get_filename()
  vim.cmd(string.format("edit %s", log_path))
end, { desc = "Show LSP log" })

require("conform").setup {
  formatters_by_ft = {
    css             = { "prettier" },
    go              = { "goimports", "gofmt" },
    markdown        = { "prettier" },
    json            = { "biome", "prettier", stop_after_first = true },
    javascript      = { "biome", "prettier", stop_after_first = true },
    typescript      = { "biome", "prettier", stop_after_first = true },
    javascriptreact = { "biome", "prettier", stop_after_first = true },
    typescriptreact = { "biome", "prettier", stop_after_first = true },
    swift           = { "swift_format" },
    toml            = { "taplo" },
    xml             = { "xmllint" }
  },
  formatters = {
    -- biome = { require_cwd = true },
  },
  default_format_opts = {
    lsp_format = "fallback",
  },
  format_on_save = function(bufnr)
    local ignore_filetypes = { "sql", "yaml", "yml" }
    if vim.tbl_contains(ignore_filetypes, vim.bo[bufnr].filetype) then
      return
    end
    if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
      return
    end
    local bufname = vim.api.nvim_buf_get_name(bufnr)
    if bufname:match("/node_modules/") then
      return
    end
    return { timeout_ms = 500, lsp_format = "fallback" }
  end,
}
-- Trim on save
nvim_on("BufWritePre", nil, function(args)
  if _G.MiniTrailspace then
    vim.api.nvim_buf_call(args.buf, MiniTrailspace.trim)
  end
end)
vim.api.nvim_create_user_command("Format", function(opts)
  local formatters = opts.args ~= "" and opts.args or nil
  require("conform").format({
    async = false,
    lsp_format = "fallback",
    formatters = formatters,
  })
end, {
  desc = "Format current buffer (specify formatter)",
  nargs = "?",
  complete = function()
    return vim.tbl_keys(require("conform").get_formatters())
  end,
})
vim.api.nvim_create_user_command("FormatDisable", function(args)
  if args.bang then
    vim.b.disable_autoformat = true
  else
    vim.g.disable_autoformat = true
  end
end, {
  desc = "Disable autoformat-on-save",
  bang = true,
})
vim.api.nvim_create_user_command("FormatEnable", function()
  vim.b.disable_autoformat = false
  vim.g.disable_autoformat = false
end, {
  desc = "Enable autoformat-on-save",
})

vim.keymap.set("n", "\\f", function()
  local is_disabled = vim.g.disable_autoformat or vim.b.disable_autoformat
  if is_disabled then
    vim.cmd("FormatEnable")
    print("  autoformat")
  else
    vim.cmd("FormatDisable")
    print("noautoformat")
  end
end, { desc = "Toggle autoformat-on-save" })

-- require("mini.ai").setup()
require("mini.move").setup()
require("mini.jump").setup()
require("mini.pick").setup()
require("mini.extra").setup()
require("mini.files").setup({
  windows = {
    preview = true,
    width_preview = 50,
  },
})
pcall(function() require("mini_preview").setup() end)
require("mini.align").setup()
-- require("mini.pairs").setup()
require("mini.jump2d").setup()
require("mini.comment").setup()
require("mini.surround").setup()
require("mini.operators").setup()
require("mini.splitjoin").setup()
require("mini.trailspace").setup()
require("mini.diff").setup {
  view = {
    style = "sign",
    signs = {
      add = "▎",
      change = "▎",
      delete = "",
    },
  },
}
require("mini.completion").setup {
  window = {
    info      = { border = "rounded" },
    signature = { border = "rounded" },
  },
}
require("markview").setup({
  preview = {
    enable = false,
  },
})
vim.api.nvim_set_hl(0, "MiniHipatternsFixme", { fg = colors.black, bg = colors.red, bold = true })
vim.api.nvim_set_hl(0, "MiniHipatternsHack", { fg = colors.black, bg = colors.orange, bold = true })
vim.api.nvim_set_hl(0, "MiniHipatternsTodo", { fg = colors.black, bg = colors.blue, bold = true })
vim.api.nvim_set_hl(0, "MiniHipatternsNote", { fg = colors.black, bg = colors.teal, bold = true })
local hipatterns = require("mini.hipatterns")
hipatterns.setup({
  highlighters = {
    fixme     = { pattern = "%f[%w]()FIXME()%f[%W]", group = "MiniHipatternsFixme" },
    hack      = { pattern = "%f[%w]()HACK()%f[%W]", group = "MiniHipatternsHack" },
    todo      = { pattern = "%f[%w]()TODO()%f[%W]", group = "MiniHipatternsTodo" },
    note      = { pattern = "%f[%w]()NOTE()%f[%W]", group = "MiniHipatternsNote" },
    hex_color = hipatterns.gen_highlighter.hex_color(),
  },
})
require("nvim-ts-autotag").setup()
