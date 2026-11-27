local M = {}

function M.save_workspace_edit_buffers(workspace_edit)
  local uris = {}

  for uri in pairs(workspace_edit.changes or {}) do
    uris[uri] = true
  end

  for _, change in ipairs(workspace_edit.documentChanges or {}) do
    if change.textDocument and change.textDocument.uri then
      uris[change.textDocument.uri] = true
    end
  end

  for uri in pairs(uris) do
    local bufnr = vim.uri_to_bufnr(uri)
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].modified then
      vim.api.nvim_buf_call(bufnr, function()
        vim.cmd("silent update")
      end)
    end
  end
end

function M.dbt_rename_handler(err, result, ctx)
  if err or not result then
    return
  end

  local client = vim.lsp.get_client_by_id(ctx.client_id)
  if not client then
    return
  end

  for _, change in ipairs(result.documentChanges or {}) do
    if change.kind == "rename" then
      local response = client:request_sync(
        "workspace/willRenameFiles",
        { files = { { oldUri = change.oldUri, newUri = change.newUri } } },
        10000,
        ctx.bufnr
      )

      if not response or response.err or not response.result then
        vim.notify(
          "dbt: could not update references for the model rename",
          vim.log.levels.ERROR
        )
        return
      end

      vim.lsp.util.apply_workspace_edit(
        response.result,
        client.offset_encoding
      )
      M.save_workspace_edit_buffers(response.result)
    end
  end

  vim.lsp.util.apply_workspace_edit(result, client.offset_encoding)
  M.save_workspace_edit_buffers(result)
end

return M
