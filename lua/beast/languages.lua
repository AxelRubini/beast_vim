-- Local language support; independent of the optional BeastVim language repos.
local M = {}
local loaded = {}

local function binary(name)
	local path = vim.fn.exepath(name)
	return path ~= "" and path or Mason.bin(name)
end

local function tools(required, callback)
	local missing = {}
	for package, executable in pairs(required) do
		if vim.fn.executable(binary(executable)) ~= 1 then
			missing[#missing + 1] = package
		end
	end
	local function ready()
		for _, executable in pairs(required) do
			if vim.fn.executable(binary(executable)) ~= 1 then
				vim.notify("Language tool unavailable: " .. executable .. ". Run ./install.sh.", vim.log.levels.ERROR)
				return
			end
		end
		callback()
	end
	if #missing == 0 then
		ready()
	else
		Mason.ensure_package(missing, ready)
	end
end

-- Prefer matching, locally installed sources when Gentoo's active sysroot
-- does not contain rust-src. A compiler upgrade never reuses an older release.
local function rust_sources()
	local result = vim.system({ "rustc", "--version" }, { text = true }):wait(2000)
	if result.code ~= 0 then
		return nil
	end
	local version = (result.stdout or ""):match("^rustc (%d+%.%d+%.%d+) ")
	if not version then
		return nil
	end
	local path = vim.fs.joinpath(vim.fn.stdpath("data"), "rust-src", version, "library")
	if vim.fn.filereadable(path .. "/std/src/lib.rs") == 1 then
		return path
	end
end

local function keys()
	return {
		{ "K", vim.lsp.buf.hover, desc = "Hover", cond = "textDocument/hover" },
		{ "<leader>rn", vim.lsp.buf.rename, desc = "Rename", cond = "textDocument/rename" },
		{ "<leader>la", vim.lsp.buf.code_action, mode = { "n", "v" }, desc = "Code action", cond = "textDocument/codeAction" },
	}
end

local function format(filetypes, formatter, executable)
	local conform = require("conform")
	conform.formatters[formatter] = { command = binary(executable) }
	for _, ft in ipairs(filetypes) do
		conform.formatters_by_ft[ft] = { formatter }
	end
end

local function tex_build()
	if vim.fn.executable("latexmk") ~= 1 then
		vim.notify("Install latexmk and a TeX distribution to build PDFs.", vim.log.levels.ERROR)
		return
	end
	vim.cmd.update()
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0, name = "texlab" })) do
		client:request("textDocument/build", { textDocument = { uri = vim.uri_from_bufnr(0) } }, function(err, result)
			local success = not err and result and result.status == 0
			vim.notify(
				success and "LaTeX build completed" or "LaTeX build failed; check Texlab diagnostics and the .log file",
				success and vim.log.levels.INFO or vim.log.levels.ERROR
			)
		end, 0)
	end
end

local definitions = {
	ocaml = {
		filetypes = { "ocaml", "ocamlinterface" },
		setup = function()
			tools({ ["ocaml-lsp"] = "ocamllsp" }, function()
				Lsp.register("ocamllsp", {
					cmd = { binary("ocamllsp") },
					filetypes = { "ocaml", "ocamlinterface" },
					root_markers = { { "dune-project", "dune-workspace" }, { "*.opam", "opam", "esy.json" }, ".git" },
					get_language_id = function(bufnr, ft)
						return (ft == "ocamlinterface" or vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":e") == "mli")
							and "ocaml.interface" or "ocaml"
					end,
					keys = keys(),
				})
			end)
			tools({ ocamlformat = "ocamlformat" }, function()
				format({ "ocaml", "ocamlinterface" }, "ocamlformat", "ocamlformat")
			end)
		end,
	},
	java = {
		filetypes = { "java" },
		setup = function()
			require("user.java").setup({ binary = binary, tools = tools, keys = keys })
		end,
	},
	xml = {
		filetypes = { "xml" },
		setup = function()
			require("user.java").setup_xml({ binary = binary, tools = tools, keys = keys })
		end,
	},
	cpp = {
		filetypes = { "c", "cpp" },
		setup = function()
			tools({ clangd = "clangd" }, function()
				Lsp.register("clangd", {
					cmd = { binary("clangd"), "--background-index", "--clang-tidy" },
					filetypes = { "c", "cpp" },
					root_markers = { "compile_commands.json", "compile_flags.txt", ".clangd", "CMakeLists.txt", ".git" },
					keys = keys(),
				})
			end)
			tools({ ["clang-format"] = "clang-format" }, function()
				format({ "c", "cpp" }, "clang_format", "clang-format")
			end)
		end,
	},
	rust = {
		filetypes = { "rust" },
		setup = function()
			tools({ ["rust-analyzer"] = "rust-analyzer" }, function()
				local rust_config = { check = { command = "check" }, cargo = { sysrootSrc = rust_sources() } }
				Lsp.register("rust_analyzer", {
					cmd = { binary("rust-analyzer") },
					filetypes = { "rust" },
					root_markers = { "Cargo.toml", "rust-project.json", ".git" },
					init_options = rust_config,
					settings = { ["rust-analyzer"] = rust_config },
					keys = keys(),
				})
			end)
			format({ "rust" }, "rustfmt", "rustfmt")
		end,
	},
	python = {
		filetypes = { "python" },
		setup = function()
			tools({ basedpyright = "basedpyright-langserver" }, function()
				Lsp.register("basedpyright", {
					cmd = { binary("basedpyright-langserver"), "--stdio" },
					filetypes = { "python" },
					root_markers = { "pyproject.toml", "pyrightconfig.json", "setup.py", "requirements.txt", ".git" },
					settings = {
						basedpyright = {
							disableOrganizeImports = true,
							analysis = {
								typeCheckingMode = "basic",
								diagnosticMode = "openFilesOnly",
								autoSearchPaths = true,
							},
						},
					},
					keys = keys(),
				})
			end)
			tools({ ruff = "ruff" }, function()
				Lsp.register("ruff", {
					cmd = { binary("ruff"), "server" },
					filetypes = { "python" },
					root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml", ".git" },
					on_attach = function(client)
						client.server_capabilities.hoverProvider = false
					end,
				})
				format({ "python" }, "ruff_format", "ruff")
			end)
		end,
	},
	latex = {
		filetypes = { "tex", "plaintex", "bib" },
		setup = function()
			tools({ texlab = "texlab" }, function()
				require("conform").formatters_by_ft.bib = { lsp_format = "prefer" }
				local bindings = keys()
				bindings[#bindings + 1] = { "<leader>lb", tex_build, desc = "Build LaTeX PDF" }
				bindings[#bindings + 1] = { "<leader>lv", function()
					for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0, name = "texlab" })) do
						client:request("textDocument/forwardSearch", vim.lsp.util.make_position_params(0, client.offset_encoding), function(err, result)
							if err or not result or result.status ~= 0 then
								vim.notify("PDF search failed; build first with <leader>lb", vim.log.levels.WARN)
							end
						end, 0)
					end
				end, desc = "Show current line in PDF" }
				Lsp.register("texlab", {
					cmd = { binary("texlab") },
					filetypes = { "tex", "plaintex", "bib" },
					root_markers = { ".texlabroot", "texlabroot", ".latexmkrc", "latexmkrc", ".git" },
					settings = {
						texlab = {
							build = { executable = "latexmk", args = { "-pdf", "-interaction=nonstopmode", "-synctex=1", "%f" }, onSave = false, forwardSearchAfter = true },
							forwardSearch = { executable = "zathura", args = { "--fork", "--synctex-forward", "%l:1:%f", "%p" } },
							latexFormatter = "latexindent",
							bibtexFormatter = "texlab",
						},
					},
					keys = bindings,
				})
			end)
			tools({ latexindent = "latexindent" }, function()
				format({ "tex", "plaintex" }, "latexindent", "latexindent")
			end)
		end,
	},
}

local function activate(name)
	if loaded[name] then
		return
	end
	loaded[name] = true
	definitions[name].setup()
end

function M.setup()
	-- Interfaces need their own Tree-sitter grammar; Neovim defaults .mli to ocaml.
	vim.filetype.add({ extension = { mli = "ocamlinterface" } })
	require("user.java").commands()
	local group = vim.api.nvim_create_augroup("BeastLanguages", { clear = true })
	for name, def in pairs(definitions) do
		vim.api.nvim_create_autocmd("FileType", {
			group = group,
			pattern = def.filetypes,
			callback = function()
				activate(name)
			end,
		})
	end
end

-- Used by install.sh while Mason calls are captured for sequential installation.
function M.install()
	for _, name in ipairs({ "cpp", "rust", "python", "latex", "java", "xml", "ocaml" }) do
		activate(name)
	end
end

return M
