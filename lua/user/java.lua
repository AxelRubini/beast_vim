-- Java and Maven support on top of Neovim's native LSP client.
local M = {}
local commands_ready = false

function M.workspace(root)
  root = vim.uv.fs_realpath(root) or vim.fs.normalize(root)
  return vim.fs.joinpath(vim.fn.stdpath('cache'), 'jdtls', vim.fn.sha256(root):sub(1, 24))
end

function M.maven_command(root, goals)
  local wrapper = vim.fs.joinpath(root, 'mvnw')
  local command
  if vim.fn.filereadable(wrapper) == 1 then
    command = vim.fn.executable(wrapper) == 1 and { wrapper } or { '/bin/sh', wrapper }
  elseif vim.fn.executable('mvn') == 1 then
    command = { vim.fn.exepath('mvn') }
  else
    return nil, 'Maven non disponibile: installare dev-java/maven-bin.'
  end
  vim.list_extend(command, goals)
  return command
end

function M.maven(goals)
  local root = vim.fs.root(0, { 'pom.xml', 'mvnw', '.mvn' })
  if not root then
    vim.notify('Nessun progetto Maven trovato (pom.xml).', vim.log.levels.WARN)
    return
  end
  local command, err = M.maven_command(root, goals)
  if not command then vim.notify(err, vim.log.levels.ERROR); return end
  -- Write only the current file; other modified buffers remain under user control.
  if vim.bo.modified then vim.cmd.update() end
  vim.cmd('botright 12new')
  local job = vim.fn.jobstart(command, {
    term = true, cwd = root,
    on_exit = function(_, code)
      vim.schedule(function()
        vim.notify('Maven ' .. table.concat(goals, ' ') .. ': ' .. (code == 0 and 'completato' or ('errore ' .. code)),
          code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR)
      end)
    end,
  })
  if job <= 0 then vim.notify('Impossibile avviare Maven.', vim.log.levels.ERROR); return end
  vim.cmd.startinsert()
end

function M.commands()
  if commands_ready then return end
  commands_ready = true
  vim.api.nvim_create_user_command('Maven', function(opts) M.maven(opts.fargs) end, {
    nargs = '+', desc = 'Esegue Maven o il wrapper del progetto in un terminale',
    complete = function() return { 'compile', 'test', 'package', 'verify', 'clean', 'install', 'dependency:tree' } end,
  })
  vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('UserJavaMavenKeys', { clear = true }),
    pattern = { 'java', 'xml' },
    callback = function(args)
      if vim.bo[args.buf].filetype == 'xml' and vim.fs.basename(vim.api.nvim_buf_get_name(args.buf)) ~= 'pom.xml' then return end
      for _, mapping in ipairs({ { '<leader>lb', 'compile' }, { '<leader>lt', 'test' }, { '<leader>lp', 'package' } }) do
        local goal = mapping[2]
        vim.keymap.set('n', mapping[1], function() M.maven({ goal }) end, { buffer = args.buf, desc = 'Maven ' .. goal })
      end
    end,
  })
end

function M.setup(ctx)
  M.commands()
  require('conform').formatters_by_ft.java = { lsp_format = 'prefer' }
  ctx.tools({ jdtls = 'jdtls' }, function()
    local bindings = ctx.keys()
    bindings[#bindings + 1] = { '<leader>lo', function()
      vim.lsp.buf.code_action({ context = { only = { 'source.organizeImports' }, diagnostics = {} }, apply = true })
    end, desc = 'Organizza import Java' }
    Lsp.register('jdtls', {
      cmd = function(dispatchers, config)
        local workspace = M.workspace(config.root_dir or vim.fn.getcwd())
        vim.fn.mkdir(workspace, 'p')
        return vim.lsp.rpc.start({ ctx.binary('jdtls'), '-data', workspace }, dispatchers, { cwd = config.root_dir })
      end,
      filetypes = { 'java' },
      root_markers = { '.mvn', 'mvnw', 'pom.xml', 'settings.gradle', 'settings.gradle.kts', 'build.gradle', '.git' },
      settings = { java = {
        eclipse = { downloadSources = true },
        maven = { downloadSources = true },
        configuration = { updateBuildConfiguration = 'interactive' },
        format = { enabled = true },
        signatureHelp = { enabled = true },
      } },
      keys = bindings,
    })
  end)
end

function M.setup_xml(ctx)
  M.commands()
  ctx.tools({ lemminx = 'lemminx' }, function()
    require('conform').formatters_by_ft.xml = { lsp_format = 'prefer' }
    Lsp.register('lemminx', {
      cmd = { ctx.binary('lemminx') }, filetypes = { 'xml' },
      root_markers = { 'pom.xml', '.git' }, keys = ctx.keys(),
    })
  end)
end
return M
