-- Let Kitty provide the editor and sidebar background.
-- Keep syntax, selections, diff colors and floating menus from the theme.
local function apply()
  for _, group in ipairs({
    "Normal", "NormalNC", "EndOfBuffer", "SignColumn", "FoldColumn",
    "LineNr", "CursorLineNr", "WinSeparator",
    "BeastExplorerNormal", "BeastExplorerEndOfBuffer",
    "BeastExplorerWinSeparator", "BeastExplorerWinBar", "BeastExplorerStickyBg",
  }) do
    if vim.fn.hlexists(group) == 1 then
      local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
      hl.bg = nil
      hl.ctermbg = nil
      vim.api.nvim_set_hl(0, group, hl)
    end
  end
end
vim.api.nvim_create_autocmd({ "VimEnter", "ColorScheme", "BufWinEnter" }, {
  group = vim.api.nvim_create_augroup("UserTerminalBackground", { clear = true }),
  callback = function() vim.schedule(apply) end,
})
apply()

require("user.terminal-bars").setup()

require("user.explorer").setup()
