local M = {}

local default_exts = {
  avif = true,
  bmp = true,
  gif = true,
  heic = true,
  icns = true,
  jpeg = true,
  jpg = true,
  png = true,
  tiff = true,
  webp = true,
}

local function is_image(path, exts)
  if type(path) ~= "string" then return false end
  local ext = vim.fn.fnamemodify(path, ":e"):lower()
  return exts[ext] == true
end

local function preview_height(max_height)
  local has_tabline = vim.o.showtabline == 2
      or (vim.o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
  local has_statusline = vim.o.laststatus > 0
  local available = vim.o.lines
      - vim.o.cmdheight
      - (has_tabline and 1 or 0)
      - (has_statusline and 1 or 0)
      - 2
  return math.max(math.min(available, max_height), 1)
end

local function get_native_preview_win(mini_files, path)
  local ok, state = pcall(mini_files.get_explorer_state)
  if not ok or not state then return nil end
  for _, win in ipairs(state.windows or {}) do
    if win.path == path and vim.api.nvim_win_is_valid(win.win_id) then
      return win.win_id
    end
  end
end

function M.setup(opts)
  opts = opts or {}
  local exts = opts.exts or default_exts
  local max_height = opts.max_height or 30
  local mini_files = require("mini.files")
  local group = vim.api.nvim_create_augroup("MiniFilesImagePreview", { clear = true })

  local state = { buf = nil, win = nil, path = nil }

  local function close()
    if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
      pcall(Snacks.image.placement.clean, state.buf)
    end
    if state.win and vim.api.nvim_win_is_valid(state.win) then
      pcall(vim.api.nvim_win_close, state.win, true)
    end
    if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
      pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
    end
    state.buf, state.win, state.path = nil, nil, nil
  end

  local function show(entry)
    local native_win = get_native_preview_win(mini_files, entry.path)
    if not native_win then return close() end

    local cfg = vim.api.nvim_win_get_config(native_win)
    local win_config = {
      relative = cfg.relative,
      row = cfg.row,
      col = cfg.col,
      width = vim.api.nvim_win_get_width(native_win),
      height = preview_height(max_height),
      border = cfg.border,
      style = "minimal",
      focusable = false,
      title = " " .. vim.fn.fnamemodify(entry.path, ":t") .. " ",
      title_pos = cfg.title_pos,
      zindex = (cfg.zindex or 99) + 1,
    }

    if
        state.path == entry.path
        and state.buf and vim.api.nvim_buf_is_valid(state.buf)
        and state.win and vim.api.nvim_win_is_valid(state.win)
    then
      vim.api.nvim_win_set_config(state.win, win_config)
      return
    end

    close()
    state.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[state.buf].bufhidden = "wipe"
    vim.bo[state.buf].buftype = "nofile"
    vim.bo[state.buf].swapfile = false

    state.win = vim.api.nvim_open_win(state.buf, false, win_config)
    state.path = entry.path

    vim.wo[state.win].fillchars = "eob: "
    vim.wo[state.win].winhighlight = "NormalFloat:MiniFilesNormal,FloatBorder:MiniFilesBorder,FloatTitle:MiniFilesTitle"

    Snacks.image.buf.attach(state.buf, { src = entry.path })
  end

  local function sync()
    local ok, entry = pcall(mini_files.get_fs_entry)
    if ok and entry and entry.fs_type == "file" and is_image(entry.path, exts) then
      show(entry)
    else
      close()
    end
  end

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "MiniFilesExplorerOpen", "MiniFilesWindowUpdate" },
    callback = function() vim.schedule(sync) end,
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "MiniFilesExplorerClose",
    callback = close,
  })
end

return M
