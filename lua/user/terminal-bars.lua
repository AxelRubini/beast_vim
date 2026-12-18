-- User overrides: keep terminal background under BeastVim bars.
local M = {}
local installed = false
local function transparent(hl)
  hl.bg = nil
  hl.ctermbg = nil
  hl.reverse = nil
  return hl
end
local function clear_base()
  for _, name in ipairs({ "Normal", "NormalNC", "EndOfBuffer", "SignColumn", "FoldColumn", "LineNr", "CursorLineNr", "WinSeparator", "BeastExplorerNormal", "BeastExplorerEndOfBuffer", "BeastExplorerWinSeparator", "StatusLine", "StatusLineNC", "TabLine", "TabLineFill", "TabLineSel", "WinBar", "WinBarNC", "CursorLine", "BeastExplorerCursorLine", "BeastExplorerWinBar", "BeastExplorerStickyBg" }) do
    if vim.fn.hlexists(name) == 1 then
      local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
      transparent(hl)
      if name == "CursorLine" or name == "BeastExplorerCursorLine" then hl.bold = true end
      vim.api.nvim_set_hl(0, name, hl)
    end
  end
  vim.api.nvim_set_hl(0, "BeastExplorerCursorLine", { bg = "#24465C", bold = true })
  vim.api.nvim_set_hl(0, "BeastExplorerActiveFileBg", { bg = "#142A3B" })
  vim.api.nvim_set_hl(0, "BeastExplorerActiveFile", { fg = "#7FC8FF", bold = true })
end
function M.setup()
  if installed then clear_base(); return end
  installed = true
  local tab = require("beast.libs.tabline.highlights")
  local get = tab.get
  tab.get = function(...)
    local groups = get(...)
    for _, hl in pairs(groups) do transparent(hl); hl.underline = nil; hl.sp = nil end
    return groups
  end
  local icons = require("beast.libs.tabline.icons")
  local set_styles = icons.set_state_styles
  icons.set_state_styles = function(styles)
    styles = vim.deepcopy(styles)
    for _, hl in pairs(styles) do transparent(hl); hl.underline = nil; hl.sp = nil end
    return set_styles(styles)
  end
  local cell = require("beast.libs.tabline.sections.cell")
  local render_cell = cell.render
  cell.render = function(...)
    local text = render_cell(...)
    -- Replace only the separator glyph, never characters in a filename.
    text = text:gsub("(%%#BeastTlSeparator[%w_]*#)▕", "%1 ")
    return text
  end
  local stl = require("beast.libs.statusline.hlgroup")
  local ensure = stl.ensure
  stl.ensure = function(spec)
    if type(spec) == "table" then
      spec = vim.deepcopy(spec)
      spec.bg = "NONE"
      spec.reverse = false
    end
    return ensure(spec)
  end
  vim.api.nvim_create_autocmd({ "VimEnter", "ColorScheme", "BufWinEnter" }, {
    group = vim.api.nvim_create_augroup("UserTransparentBars", { clear = true }),
    callback = function() vim.schedule(clear_base) end,
  })
  require("beast.hl_reload").reload_highlights()
  clear_base()
  vim.cmd("redrawstatus")
  vim.cmd("redrawtabline")
end
return M
