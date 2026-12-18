-- Close the sidebar only after a file was successfully opened.
local M = {}
local installed = false
function M.setup()
  if installed then return end
  installed = true
  local config = require("beast.libs.explorer.config")
  local state = require("beast.libs.explorer.state")
  for _, name in ipairs({ "open", "split_open" }) do
    local action = require("beast.libs.explorer.actions." .. name)
    local original = action.run
    action.run = function(...)
      local node = state.current_node({ show_hidden = config.show_hidden })
      local result = original(...)
      if node and not node.dir and vim.api.nvim_buf_get_name(0) == node.path then
        local target = vim.api.nvim_get_current_win()
        require("beast.libs.explorer").close()
        if vim.api.nvim_win_is_valid(target) then vim.api.nvim_set_current_win(target) end
      end
      return result
    end
    if state.view and state.view:is_valid() then
      for lhs, mapped in pairs(config.mappings) do
        if mapped == name then
          vim.keymap.set("n", lhs, action.run, { buffer = state.view.buf, silent = true, nowait = true })
        end
      end
    end
  end
end
return M
