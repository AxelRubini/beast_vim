-- Run: nvim --clean --headless -l tests/test-languages.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local executables = {
	clangd = true,
	["clang-format"] = true,
	rustfmt = true,
	["basedpyright-langserver"] = true,
	ruff = true,
	texlab = true,
	latexindent = true,
}
vim.fn.exepath = function(name)
	return executables[name] and ("/tools/" .. name) or ""
end
vim.fn.executable = function(path)
	return executables[path:match("[^/]+$")] and 1 or 0
end
local servers, registrations, pending = {}, {}, {}
_G.Lsp = {
	register = function(name, spec)
		servers[name] = spec
		registrations[name] = (registrations[name] or 0) + 1
	end,
}
_G.Mason = {
	bin = function(name)
		return "/mason/" .. name
	end,
	ensure_package = function(names, callback)
		pending[#pending + 1] = { names, callback }
	end,
}
local conform = { formatters = {}, formatters_by_ft = {} }
package.loaded.conform = conform
require("beast.languages").setup()
local function ft(name)
	vim.api.nvim_exec_autocmds("FileType", { pattern = name })
end

ft("c")
ft("cpp")
assert(registrations.clangd == 1, "C and C++ should share one clangd setup")
assert(#pending == 0, "Existing system tools should not be reinstalled")
assert(conform.formatters_by_ft.cpp[1] == "clang_format")
ft("rust")
assert(not servers.rust_analyzer, "Do not enable a server before installation")
assert(#pending == 1 and pending[1][1][1] == "rust-analyzer")
executables["rust-analyzer"] = true
pending[1][2]()
assert(servers.rust_analyzer.cmd[1] == "/tools/rust-analyzer")
ft("python")
assert(servers.basedpyright.settings.basedpyright.analysis.typeCheckingMode == "basic")
assert(not servers.basedpyright.settings.basedpyright.analysis.ignore)
assert(vim.deep_equal(servers.basedpyright.filetypes, { "python" }), "Python server must not attach to TOML")
assert(conform.formatters_by_ft.python[1] == "ruff_format")
local client = { server_capabilities = { hoverProvider = true } }
servers.ruff.on_attach(client)
assert(client.server_capabilities.hoverProvider == false, "Python hover belongs to basedpyright")
ft("tex")
ft("bib")
assert(registrations.texlab == 1)
assert(not servers.texlab.settings.texlab.build.onSave, "Build only on request")
assert(conform.formatters_by_ft.tex[1] == "latexindent")
assert(conform.formatters_by_ft.bib.lsp_format == "prefer")
ft("javascript")
assert(not servers.tsgo)
print("PASS: shared C/C++ setup, tool reuse, install gating, Python diagnostics and LaTeX setup")
os.exit(0)
