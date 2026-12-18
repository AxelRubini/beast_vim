-- Lua support is retained for maintaining the editor configuration.
-- C/C++, Rust, Python, OCaml, Java and LaTeX are configured locally in beast.languages.
return {
	{
		name = "cornelis",
		src = gh("agda/cornelis"),
		version = "v2.8.0",
		dependencies = { "nvim-hs.vim", "vim-textobj-user" },
		lazy = { filetype = { "agda", "markdown.agda" } },
		init = function()
			require("user.agda").init()
		end,
		config = function()
			require("user.agda").setup()
		end,
	},
	{ name = "nvim-hs.vim", src = gh("neovimhaskell/nvim-hs.vim") },
	{ name = "vim-textobj-user", src = gh("kana/vim-textobj-user") },
	{
		name = "lua_ls",
		src = gh("BeastVim/lua_ls"),
		lazy = { filetype = "lua" },
		config = function()
			require("lua_ls").setup()
		end,
	},
}
