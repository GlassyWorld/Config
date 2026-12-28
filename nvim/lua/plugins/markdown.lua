local cli = "markdownlint-cli2"
local fallback = vim.fn.stdpath("config") .. "/personal.markdownlint.json"
local configs = {
  ".markdownlint-cli2.jsonc",
  ".markdownlint-cli2.yaml",
  ".markdownlint-cli2.cjs",
  ".markdownlint-cli2.mjs",
  ".markdownlint.jsonc",
  ".markdownlint.json",
  ".markdownlint.yaml",
  ".markdownlint.yml",
  ".markdownlint.cjs",
  ".markdownlint.mjs",
}

-- stdin 没有文件名，从文档目录向上定位配置，避免误用启动目录的规则。
local function policy(filename)
  local base = vim.fs.dirname(filename)
  for dir in vim.fs.parents(filename) do
    for _, name in ipairs(configs) do
      if vim.uv.fs_stat(dir .. "/" .. name) then
        return dir, {}
      end
    end
    local package_file = dir .. "/package.json"
    if vim.fn.filereadable(package_file) == 1 then
      local ok, pkg = pcall(function()
        return vim.json.decode(table.concat(vim.fn.readfile(package_file), "\n"))
      end)
      if ok and type(pkg) == "table" and pkg[cli] ~= nil then
        return dir, {}
      end
    end
    if vim.uv.fs_stat(dir .. "/.git") then
      break
    end
  end
  return base, { "--config", fallback }
end

local function markdown(buf)
  local ft = vim.bo[buf].filetype
  return ft == "markdown" or ft == "markdown.mdx"
end

return {
  {
    "mfussenegger/nvim-lint",
    opts = function(_, opts)
      -- 仅接管 Markdown 的自动检查，其他语言沿用 LazyVim 的事件和防抖。
      opts.linters[cli] = {
        condition = function()
          return not markdown(0)
        end,
      }
    end,
    init = function()
      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
        group = vim.api.nvim_create_augroup("personal_markdown_lint", { clear = true }),
        callback = function(ev)
          local buf = ev.buf
          vim.schedule(function()
            if not vim.api.nvim_buf_is_loaded(buf) or not markdown(buf) or vim.bo[buf].buftype ~= "" then
              return
            end
            local filename = vim.api.nvim_buf_get_name(buf)
            if filename == "" then
              return
            end
            local cwd, args = policy(filename)
            vim.api.nvim_buf_call(buf, function()
              require("lint").try_lint(cli, {
                cwd = cwd,
                wrap_linter = function(linter)
                  linter.args = vim.list_extend(args, linter.args)
                  return linter
                end,
              })
            end)
          end)
        end,
      })
    end,
  },
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      local formatter = opts.formatters[cli]
      formatter.cwd = function(_, ctx)
        return (policy(ctx.filename))
      end
      formatter.prepend_args = function(_, ctx)
        local _, args = policy(ctx.filename)
        return args
      end
    end,
  },
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local text = opts.diagnostics.virtual_text
      local format = text.format
      text.format = function(d)
        if d.severity == vim.diagnostic.severity.WARN and markdown(d.bufnr) then
          return nil
        end
        if format then
          return format(d)
        end
        return d.message
      end
    end,
  },
}
