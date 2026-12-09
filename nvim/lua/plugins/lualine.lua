-- Lualine 状态栏：药丸胶囊风格（Nerd Font 圆角帽  / ）
-- 每个逻辑分组是一个实心胶囊，胶囊之间用透明间隔分开，浮在透明背景上。
return {
  "nvim-lualine/lualine.nvim",
  opts = function(_, opts)
    local auto = require("lualine.themes.auto")

    local colors = {
      -- Catppuccin Mocha palette
      base = "#1e1e2e", -- 背景
      mantle = "#181825", -- 背景高亮
      crust = "#11111b",
      surface0 = "#313244",
      surface1 = "#45475a",
      surface2 = "#585b70",
      overlay0 = "#6c7086", -- 注释 / 次要内容
      overlay1 = "#7f849c",
      overlay2 = "#9399b2",
      subtext0 = "#a6adc8",
      subtext1 = "#bac2de",
      text = "#cdd6f4", -- 正文
      rosewater = "#f5e0dc",
      flamingo = "#f2cdcd",
      pink = "#f5c2e7",
      mauve = "#cba6f7",
      red = "#f38ba8",
      maroon = "#eba0ac",
      peach = "#fab387",
      yellow = "#f9e2af",
      green = "#a6e3a1",
      teal = "#94e2d5",
      sky = "#89dceb",
      sapphire = "#74c7ec",
      blue = "#89b4fa",
      lavender = "#b4befe",
    }

    -- 让所有 section 默认背景透明，胶囊才能浮在透明底上
    local modes = { "normal", "insert", "visual", "replace", "command", "inactive", "terminal" }
    for _, mode in ipairs(modes) do
      if auto[mode] then
        for _, sec in ipairs({ "a", "b", "c", "x", "y", "z" }) do
          if auto[mode][sec] then
            auto[mode][sec].bg = "NONE"
          end
        end
      end
    end

    -- 把一个组件包装成胶囊：实心背景 + 左右圆角帽
    local function pill(spec, bg, fg)
      spec = vim.deepcopy(spec)
      spec.color = { fg = fg or colors.base, bg = bg, gui = "bold" }
      spec.separator = { left = "\u{e0b6}", right = "\u{e0b4}" } --  
      spec.padding = { left = 1, right = 1 }
      return spec
    end

    -- 胶囊之间的透明间隔
    local function gap()
      return { function()
        return " "
      end, color = { fg = "NONE", bg = "NONE" }, separator = "", padding = 0 }
    end

    local function custom_branch()
      local gitsigns = vim.b.gitsigns_head
      local fugitive = vim.fn.exists("*FugitiveHead") == 1 and vim.fn.FugitiveHead() or ""
      local branch = gitsigns or fugitive
      if branch == nil or branch == "" then
        return ""
      else
        return " " .. branch
      end
    end

    local function buffer_position()
      local bufnr_list = vim.fn.getbufinfo({ buflisted = 1 })
      local total = #bufnr_list
      local current_bufnr = vim.api.nvim_get_current_buf()
      local current_index = 0

      for i, buf in ipairs(bufnr_list) do
        if buf.bufnr == current_bufnr then
          current_index = i
          break
        end
      end

      return string.format(" %d/%d", current_index, total)
    end

    local function filesize()
      local size = vim.fn.getfsize(vim.api.nvim_buf_get_name(0))
      if size < 0 then
        return "-"
      else
        if size < 1024 then
          return size .. "B"
        elseif size < 1024 * 1024 then
          return string.format("%.1fK", size / 1024)
        elseif size < 1024 * 1024 * 1024 then
          return string.format("%.1fM", size / (1024 * 1024))
        else
          return string.format("%.1fG", size / (1024 * 1024 * 1024))
        end
      end
    end

    opts.options = vim.tbl_deep_extend("force", opts.options or {}, {
      theme = auto,
      component_separators = "",
      section_separators = "",
      globalstatus = true,
      disabled_filetypes = { statusline = {}, winbar = {} },
    })

    -- 同色相邻的组件拼成一个视觉胶囊；不同胶囊之间用 gap() 隔开。
    opts.sections = {
      lualine_a = {
        pill({ "mode", fmt = function(str)
          return str:sub(1, 1)
        end }, colors.red),
      },
      lualine_b = {
        gap(),
        pill({ custom_branch }, colors.green),
        pill({
          "diff",
          colored = false,
          symbols = { added = "+", modified = "~", removed = "-" },
          source = nil,
        }, colors.green),
      },
      lualine_c = {
        gap(),
        pill({ "filetype", icon_only = true, colored = false }, colors.blue),
        pill({
          "filename",
          file_status = true,
          path = 0,
          shorting_target = 20,
          symbols = {
            modified = "[+]",
            readonly = "[-]",
            unnamed = "[?]",
            newfile = "[!]",
          },
        }, colors.blue),
        gap(),
        pill({ buffer_position }, colors.yellow),
      },
      lualine_x = {
        pill({
          "fileformat",
          symbols = {
            unix = "",
            dos = "",
            mac = "",
          },
        }, colors.yellow),
        pill({ "encoding" }, colors.yellow),
        pill({ filesize }, colors.yellow),
      },
      lualine_y = {
        gap(),
        pill({
          "diagnostics",
          sources = { "nvim_diagnostic", "coc" },
          sections = { "error", "warn", "info", "hint" },
          diagnostics_color = {
            error = { fg = colors.red, bg = colors.teal, gui = "bold" },
            warn = { fg = colors.yellow, bg = colors.teal, gui = "bold" },
            info = { fg = colors.blue, bg = colors.teal, gui = "bold" },
            hint = { fg = colors.sapphire, bg = colors.teal, gui = "bold" },
          },
          symbols = {
            error = "󰅚 ",
            warn = "󰀪 ",
            info = "󰋽 ",
            hint = "󰌶 ",
          },
          colored = true,
          update_in_insert = false,
          always_visible = true,
        }, colors.teal),
      },
      lualine_z = {
        gap(),
        pill({ "progress" }, colors.red),
        pill({ "location" }, colors.red),
      },
    }

    return opts
  end,
}
