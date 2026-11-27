local utils = require("lsp.utils")

-- LUA
vim.filetype.add({
  extension = {
    gotmpl = "gotmpl",
  },
})

vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = {
        version = "LuaJIT",
      },
      diagnostics = {
        globals = { "vim" },
      },
    },
  },
})

-- GO
vim.lsp.config("gopls", {
  settings = {
    gopls = {
      completeUnimported = true,
      usePlaceholders = true,
      analyses = {
        unusedparams = true,
      },
    },
  },

  on_attach = function(_, bufnr)
    -- Enable organizing imports on save
    vim.api.nvim_create_autocmd("BufWritePre", {
      group = vim.api.nvim_create_augroup("GoFormat", { clear = true }),
      buffer = bufnr,
      callback = function()
        vim.lsp.buf.code_action({
          apply = true,
          context = {
            only = { "source.organizeImports" },
            diagnostics = {},
          },
          bufnr = bufnr,
        })
      end,
    })
  end,
})

vim.lsp.config("ty", {
  root_markers = { "pyproject.toml", "uv.lock", ".python-version", ".git" },
  workspace_required = true,
})

vim.lsp.config("dbt", {
  filetypes = { "sql", "dbt" },
  cmd = function(dispatchers, config)
    return vim.lsp.rpc.start({ "dbt", "lsp" }, dispatchers, {
      cwd = config.cmd_cwd or config.root_dir,
      env = config.cmd_env,
    })
  end,
  handlers = {
    ["textDocument/rename"] = utils.dbt_rename_handler,
  },
})

local enabled_servers = {
  "lua_ls",
  "gopls",
  "ty",
  "svelte",
  "tailwindcss",
  "dbt",
}

vim.lsp.enable(enabled_servers)
