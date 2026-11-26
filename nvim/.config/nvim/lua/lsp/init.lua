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

local enabled_servers = {
  "lua_ls",
  "gopls",
  "ty",
  "svelte",
  "tailwindcss",
}

local dbt_ls_bin = vim.env.DBT_LS_BIN
if not dbt_ls_bin or dbt_ls_bin == "" then
  dbt_ls_bin = vim.fn.exepath("dbt-ls")
end

if dbt_ls_bin ~= "" and vim.fn.executable(dbt_ls_bin) == 1 then
  vim.lsp.config("dbt-ls", {
    cmd = {
      dbt_ls_bin,
      "--log-level",
      "trace",
    },
    filetypes = { "sql" },
    root_markers = { "dbt_project.yml", "dbt_project.yaml" },
    workspace_required = true,
  })

  table.insert(enabled_servers, "dbt-ls")
end

vim.lsp.enable(enabled_servers)
