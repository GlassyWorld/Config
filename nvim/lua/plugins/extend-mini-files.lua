local function windows()
  local cols = vim.o.columns
  return {
    width_nofocus = 20,
    width_focus = 50,
    preview = cols >= 120,
    width_preview = cols >= 200 and 100 or cols >= 160 and 80 or 60,
  }
end

local function open(path)
  local stat = path and path ~= "" and vim.uv.fs_stat(path)
  if not stat or (stat.type ~= "directory" and stat.type ~= "file") then
    path = vim.fn.getcwd()
  end
  require("mini.files").open(path, true, { windows = windows() })
end

return {
  "nvim-mini/mini.files",
  keys = {
    {
      "<leader>e",
      function()
        open(vim.api.nvim_buf_get_name(0))
      end,
      desc = "打开 mini.files（当前文件，缺失时使用工作目录）",
    },
    {
      "<leader>E",
      function()
        open(vim.fn.getcwd())
      end,
      desc = "打开 mini.files（当前工作目录）",
    },
    {
      "<leader>fm",
      function()
        open(LazyVim.root())
      end,
      desc = "打开 mini.files（项目根目录）",
    },
  },
  opts = function(_, opts)
    opts.options = vim.tbl_extend("force", opts.options or {}, { use_as_default_explorer = true })
    opts.windows = vim.tbl_extend("force", opts.windows or {}, windows())
    vim.api.nvim_create_autocmd("VimResized", {
      group = vim.api.nvim_create_augroup("personal_mini_files_layout", { clear = true }),
      callback = function()
        local files = package.loaded["mini.files"]
        if files then
          local layout = windows()
          files.config.windows = vim.tbl_extend("force", files.config.windows, layout)
          files.refresh({ windows = layout })
        end
      end,
    })
  end,
}
