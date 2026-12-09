-- Bufferline 顶部 Buffer/Tab 栏：药丸胶囊风格
-- 通过 padded_slant 的左右分隔符 + 圆角帽 /，并把分隔符高亮改成透明背景实现浮空胶囊。
local diagnostic_icons = {
  error = " ",
  warning = " ",
  info = " ",
  hint = "󰌵 ",
  other = " ",
}

local function diagnostics_indicator(count, level)
  return (diagnostic_icons[level] or diagnostic_icons.other) .. count
end

local function configure_neo_tree_offset(offsets)
  offsets = offsets or {}

  local neo_tree = {
    filetype = "neo-tree",
    text = "File Explorer",
    highlight = "Directory",
    text_align = "center",
  }

  for index, offset in ipairs(offsets) do
    if offset.filetype == neo_tree.filetype then
      offsets[index] = vim.tbl_deep_extend("force", offset, neo_tree)
      return offsets
    end
  end

  table.insert(offsets, neo_tree)
  return offsets
end

local colors = {
  base = "#1e1e2e",
  subtext0 = "#a6adc8",
  subtext1 = "#bac2de",
  overlay0 = "#6c7086",
  surface1 = "#45475a",
  peach = "#fab387",
  red = "#f38ba8",
  yellow = "#f9e2af",
  blue = "#89b4fa",
  sapphire = "#74c7ec",
}

-- 生成胶囊风格的高亮覆盖：活动 = 蜜桃色实心，非活动 = 灰色实心，分隔帽透明背景。
local function pill_highlights()
  local active_bg, active_fg = colors.peach, colors.base
  local inactive_bg, inactive_fg = colors.surface1, colors.subtext1

  local h = {}

  local sel = { fg = active_fg, bg = active_bg }
  local vis = { fg = inactive_fg, bg = inactive_bg }
  local norm = { fg = inactive_fg, bg = inactive_bg }

  for _, base in ipairs({ "buffer", "numbers", "close_button", "diagnostic", "modified", "duplicate", "pick" }) do
    h[base .. "_selected"] = vim.deepcopy(sel)
    h[base .. "_visible"] = vim.deepcopy(vis)
    h[base] = vim.deepcopy(norm)
  end
  h.buffer_selected.bold = true

  -- 诊断图标：错误红 / 警告黄 / 信息蓝 / 提示青，背景跟随胶囊
  local diag = { error = colors.red, warning = colors.yellow, info = colors.blue, hint = colors.sapphire }
  for name, fg in pairs(diag) do
    for _, suffix in ipairs({ "_selected", "_visible", "" }) do
      local bg = suffix == "_selected" and active_bg or inactive_bg
      h[name .. suffix] = { fg = fg, bg = bg }
      h[name .. "_diagnostic" .. suffix] = { fg = fg, bg = bg }
    end
  end

  -- 圆角帽：前景 = 胶囊填充色，背景透明，胶囊才能浮空
  h.separator_selected = { fg = active_bg, bg = "NONE" }
  h.separator_visible = { fg = inactive_bg, bg = "NONE" }
  h.separator = { fg = inactive_bg, bg = "NONE" }
  h.tab_separator_selected = { fg = active_bg, bg = "NONE" }
  h.tab_separator = { fg = inactive_bg, bg = "NONE" }

  -- 标签栏整体透明
  h.fill = { fg = colors.overlay0, bg = "NONE" }
  h.background = { fg = inactive_fg, bg = inactive_bg }
  h.trunc_marker = { fg = colors.overlay0, bg = "NONE" }
  -- indicator 已禁用（style="none"），但保留其占位空格与胶囊同底色，避免透明缝隙
  h.indicator_selected = { fg = active_bg, bg = active_bg }
  h.indicator_visible = { fg = inactive_bg, bg = inactive_bg }
  h.offset_separator = { fg = colors.overlay0, bg = "NONE" }

  return h
end

-- slant 分隔符会在左圆角帽后插入一个透明空格（indicator），使左帽与胶囊体之间出现黑缝。
-- 这里包装 bufferline.ui.element，把该空格去掉，让左帽直接紧贴胶囊体。
local function patch_indicator_space()
  local ui = require("bufferline.ui")
  if ui._pill_patched then
    return
  end
  ui._pill_patched = true

  local orig_element = ui.element
  ui.element = function(state, element)
    local result = orig_element(state, element)
    local component = element and element.component
    if type(component) == "function" then
      element.component = function(next_item)
        local segments = component(next_item)
        for _, seg in ipairs(segments) do
          if seg and seg.highlight == nil and seg.text == " " then
            seg.text = ""
            break
          end
        end
        return segments
      end
    end
    return result
  end
end

return {
  "akinsho/bufferline.nvim",
  opts = function(_, opts)
    -- 用圆角帽替换 slant 样式的斜角分隔符，实现左右胶囊帽。
    -- padded_slant 的两个字符分别是 [右分隔符, 左分隔符]。
    -- 右帽 = 帽 + 空格（空格用于胶囊之间的间隔），左帽 = 仅帽（与胶囊体紧贴）。
    -- 用 nr2char 构造，避免源码里不可见空格带来的歧义。
    local constants = require("bufferline.constants")
    local right_cap = vim.fn.nr2char(0xe0b4) -- 
    local left_cap = vim.fn.nr2char(0xe0b6) -- 
    constants.sep_chars.padded_slant = { right_cap .. " ", left_cap }

    opts.options = vim.tbl_deep_extend("force", opts.options or {}, {
      mode = "buffers",
      separator_style = "padded_slant",
      always_show_bufferline = true,
      show_buffer_close_icons = true,
      show_close_icon = false,
      diagnostics = "nvim_lsp",
      diagnostics_indicator = diagnostics_indicator,
      -- 活动缓冲区已经用蜜桃色胶囊标识，无需额外的 ● 指示器（会引入透明缝隙）
      indicator = { style = "none" },
    })

    opts.options.offsets = configure_neo_tree_offset(opts.options.offsets)
    -- 完全覆盖高亮：LazyVim 会注入 Catppuccin 的 bufferline 主题函数，这里用胶囊配色替换它
    opts.highlights = pill_highlights()

    -- 去掉左帽后的透明空格（必须等 bufferline.ui 加载后执行）
    patch_indicator_space()

    return opts
  end,
}
