-- Invoked by install.sh. Avoid UI replacements and surface swallowed setup errors.
local errors = {}
local function report(message, level)
	local text = type(message) == "table" and table.concat(message, "\n") or tostring(message)
	io.stdout:write(text .. "\n")
	io.stdout:flush()
	if level == vim.log.levels.ERROR then
		errors[#errors + 1] = text
	end
end
vim.notify = report

local function check_errors()
	assert(#errors == 0, table.concat(errors, "\n"))
end

-- A bounded wait for an actual callback, not just a file appearing mid-install.
local function await(label, start)
	report(label)
	local done, success, detail = false, false, nil
	start(vim.schedule_wrap(function(ok, err)
		success, detail, done = ok, err, true
	end))
	local elapsed = 0
	while not done and elapsed < 600000 do
		vim.wait(1000, function()
			return done
		end, 20)
		elapsed = elapsed + 1000
		if not done and elapsed % 30000 == 0 then
			report("Still working: " .. label)
		end
	end
	assert(done, label .. " timed out after 10 minutes; rerun install.sh to retry")
	assert(success, label .. " failed: " .. tostring(detail))
	check_errors()
end

local function main()
	local root = assert(vim.env.BEAST_INSTALL_ROOT)
	vim.opt.runtimepath:prepend(root)
	-- Also expose the site's parsers when running with --clean.
	vim.opt.runtimepath:prepend(vim.fn.stdpath("data") .. "/site")
	vim.opt.packpath:prepend(vim.fn.stdpath("data") .. "/site")
	local notify = require("beast.libs.notify")
	notify.setup = function()
		vim.notify = report
	end

	local beast = require("beast")
	local setup, options = beast.setup, nil
	beast.setup = function(opts)
		options = opts
		return setup(opts)
	end
	dofile(root .. "/init.lua")
	assert(options, "init.lua did not call beast.setup")
	vim.api.nvim_exec_autocmds("VimEnter", {})
	vim.wait(100, function()
		return false
	end)
	check_errors()

	-- Discover requirements without starting clients or asynchronous installers.
	local packages, parsers, callbacks = {}, {}, {}
	for _, entry in ipairs((options.treesitter or {}).ensure_installed or {}) do
		parsers[type(entry) == "table" and entry[1] or entry] = true
	end
	local ensure_package, ensure_parser = Mason.ensure_package, Treesitter.ensure_parser
	Mason.ensure_package = function(names, callback)
		for _, name in ipairs(names) do
			packages[name] = true
		end
		if callback then
			callbacks[#callbacks + 1] = callback
		end
	end
	Treesitter.ensure_parser = function(lang)
		parsers[lang] = true
	end
	local state = require("beast.libs.packer.state")
	for _, name in ipairs(vim.fn.sort(vim.tbl_keys(state.plugins))) do
		local spec = state.plugins[name]
		if spec.lazy and type(spec.lazy) == "table" and spec.lazy.filetype then
			state.load(name, { type = "install", detail = "validate filetype plugin" })
		end
	end
	require("beast.languages").install()
	Mason.ensure_package, Treesitter.ensure_parser = ensure_package, ensure_parser
	check_errors()

	require("mason")
	local registry = require("mason-registry")
	await("Refresh Mason registry", function(done)
		registry.refresh(done)
	end)
	for _, name in ipairs(vim.fn.sort(vim.tbl_keys(packages))) do
		if not registry.has_package(name) then
			await("Update Mason registry", function(done)
				registry.update(done)
			end)
		end
		local pkg = registry.get_package(name)
		if not pkg:is_installed() then
			await("Install " .. name, function(done)
				pkg:install(nil, done)
			end)
		end
		assert(pkg:is_installed(), "Missing Mason package: " .. name)
		report("Tool installed: " .. name)
	end
	for _, callback in ipairs(callbacks) do
		callback()
	end
	check_errors()

	Treesitter.setup(options.treesitter or {})
	local installer = require("beast.libs.treesitter.install")
	local registry_parsers = require("beast.libs.treesitter.parsers")
	for _, lang in ipairs(vim.fn.sort(vim.tbl_keys(parsers))) do
		if not pcall(vim.treesitter.language.inspect, lang) then
			local info = registry_parsers.get(lang)
			await("Install parser " .. lang, function(done)
				installer.install(lang, info.url, info.revision, { location = info.location, generate = info.generate }, done)
			end)
		end
		await("Ensure queries for " .. lang, function(done)
			installer.ensure_queries(lang, function()
				done(true)
			end)
		end)
		assert(pcall(vim.treesitter.language.inspect, lang), "Parser unavailable: " .. lang)
		for _, kind in ipairs({ "highlights", "folds", "indents" }) do
			local query = vim.treesitter.query.get(lang, kind)
			if kind == "highlights" then
				assert(query, "Missing highlights for " .. lang)
			end
		end
		report("Parser and queries verified: " .. lang)
	end
	check_errors()
	report("Installation complete. Start Neovim with NVIM_APPNAME=" .. vim.env.NVIM_APPNAME)
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	io.stderr:write("Installation failed:\n" .. tostring(err) .. "\n")
end
-- No session saving or UI shutdown callbacks in this provisioning process.
os.exit(ok and 0 or 1)
