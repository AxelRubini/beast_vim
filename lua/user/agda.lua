-- Cornelis speaks Agda's interaction protocol, rather than LSP.
local M = {}
local filetypes = { "agda", "markdown.agda" }

function M.init()
	vim.g.cornelis_use_global_binary = 1
	vim.g.cornelis_split_location = "bottom"
	vim.g.cornelis_max_size = 12
	-- Register before the lazy plugin is on runtimepath, including literate files.
	vim.filetype.add({
		extension = { agda = "agda", lagda = "agda" },
		pattern = {
			[".*%.lagda%..*"] = "agda",
			[".*%.lagda%.md"] = { "markdown.agda", { priority = 10 } },
		},
	})
end

local function attach(buf)
	if not vim.api.nvim_buf_is_valid(buf) or not vim.tbl_contains(filetypes, vim.bo[buf].filetype) then
		return
	end
	vim.api.nvim_buf_call(buf, function()
		-- FileType's built-in ftplugin handler has already run on the first
		-- lazy load. Source Cornelis explicitly for that buffer only.
		if not vim.b.cornelis_ftplugin then
			vim.cmd("runtime! ftplugin/agda.vim")
		end
		-- BeastVim disables legacy syntax globally. Cornelis uses these groups
		-- for its semantic highlighting, so enable them only in Agda buffers.
		vim.b.current_syntax = nil
		vim.bo.syntax = "agda"
		vim.cmd("runtime! syntax/agda.vim")
		vim.bo.expandtab = true
		vim.bo.shiftwidth = 2

		local bindings = {
			{ "<leader>ll", function() vim.cmd.update(); vim.cmd.CornelisLoad() end, "Load / type-check Agda" },
			{ "<leader>lg", "CornelisGoals", "Agda goals" },
			{ "K", "CornelisTypeContext", "Agda goal type and context" },
			{ "<leader>li", "CornelisTypeContextInfer", "Agda goal and inferred type" },
			{ "<leader>l<Space>", "CornelisGive", "Fill Agda goal with hole contents" },
			{ "<leader>lr", "CornelisRefine", "Refine Agda goal" },
			{ "<leader>lc", "CornelisMakeCase", "Agda case split" },
			{ "<leader>la", "CornelisAuto", "Agda proof search" },
			{ "<leader>ls", "CornelisSolve", "Solve Agda constraints" },
			{ "<leader>ln", "CornelisNormalize", "Normalize Agda expression" },
			{ "<leader>lR", "CornelisRestart", "Restart Agda" },
			{ "<leader>lq", "CornelisCloseInfoWindows", "Close Agda information" },
			{ "gd", "CornelisGoToDefinition", "Agda definition" },
			{ "[g", "CornelisPrevGoal", "Previous Agda goal" },
			{ "]g", "CornelisNextGoal", "Next Agda goal" },
		}
		for _, binding in ipairs(bindings) do
			local rhs = binding[2]
			if type(rhs) == "string" then rhs = "<cmd>" .. rhs .. "<cr>" end
			vim.keymap.set("n", binding[1], rhs, { buffer = buf, silent = true, desc = binding[3] })
		end
	end)
end

function M.setup()
	local group = vim.api.nvim_create_augroup("UserAgda", { clear = true })
	local saved_timeout
	vim.api.nvim_create_autocmd("InsertEnter", {
		group = group,
		callback = function(ev)
			if vim.tbl_contains(filetypes, vim.bo[ev.buf].filetype) and not saved_timeout then
				saved_timeout = vim.o.timeoutlen
				vim.o.timeoutlen = math.max(saved_timeout, 1500)
			end
		end,
	})
	vim.api.nvim_create_autocmd({ "InsertLeave", "BufLeave" }, {
		group = group,
		callback = function()
			if saved_timeout then
				vim.o.timeoutlen = saved_timeout
				saved_timeout = nil
			end
		end,
	})
	vim.api.nvim_create_autocmd("FileType", { group = group, pattern = filetypes, callback = function(ev) attach(ev.buf) end })
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) then attach(buf) end
	end
end

return M
