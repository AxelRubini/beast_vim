---@type Beast.Packer.PluginSpec[]
return {
	{
		name = "copilot.vim",
		src = gh("github/copilot.vim"),
		lazy = false,
		init = function()
			-- Use the language server shipped with copilot.vim.
			vim.g.copilot_npx_command = {}
			vim.g.copilot_no_tab_map = true
			vim.g.copilot_filetypes = { ["*"] = false, agda = true, ["markdown.agda"] = true }
		end,
		config = function()
			vim.keymap.set("n", "<leader>uC", function()
				local enabled = vim.g.copilot_enabled
				if enabled == false or enabled == 0 then
					vim.cmd("Copilot enable")
				else
					vim.cmd("Copilot disable")
				end
			end, { desc = "Toggle Copilot" })
			vim.keymap.set("i", "<M-l>", 'copilot#Accept("")', {
				expr = true,
				replace_keycodes = false,
				desc = "Accept Copilot suggestion",
			})
		end,
	},
	{
		name = "lazydev.nvim",
		src = gh("folke/lazydev.nvim"),
		lazy = {
			filetype = "lua",
			cmd = "LazyDev",
		},
		config = function()
			require("lazydev").setup({
				library = {
					{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				},
			})
		end,
	},
}
