-- lua/lingma/ui.lua
-- UI 相关：显示建议、浮动窗口
local M = {}

M._current_win = nil      -- 预览窗口
M._current_buf = nil      -- 预览 buffer
M._current_content = ""

-- 保存主上下文
M._main_win = nil         -- 保存调用时的主窗口
M._main_buf = nil         -- 保存主 buffer
M._main_cursor = nil      -- 保存光标位置

function M.show_preview(content)
  if not content or content == "" then
    vim.notify("❌ 无内容可预览", vim.log.levels.WARN)
    return
  end

  -- === 保存主上下文 ===
  M._main_win = vim.api.nvim_get_current_win()
  M._main_buf = vim.api.nvim_win_get_buf(M._main_win)
  M._main_cursor = vim.api.nvim_win_get_cursor(M._main_win)  -- {row, col}

  M._current_content = content

  local lines = vim.split(content, "\n", { trimempty = true })
  if #lines == 0 then lines = { "" } end

  -- 创建预览 buffer
  local preview_buf = vim.api.nvim_create_buf(false, true)
  if not preview_buf then
    vim.notify("❌ 无法创建预览 buffer", vim.log.levels.ERROR)
    return
  end

  pcall(vim.api.nvim_buf_set_lines, preview_buf, 0, -1, false, lines)
  pcall(vim.api.nvim_buf_set_option, preview_buf, "bufhidden", "wipe")
  pcall(vim.api.nvim_buf_set_option, preview_buf, "modifiable", false)

  local width = math.max(vim.fn.strwidth(content), 30)
  local height = #lines

  local preview_win = vim.api.nvim_open_win(preview_buf, false, {
    relative = "cursor",
    width = width,
    height = height,
    row = 1,
    col = 0,
    style = "minimal",
    border = "rounded"
  })

  if not pcall(vim.api.nvim_win_is_valid, preview_win) then
    pcall(vim.api.nvim_buf_delete, preview_buf, { force = true })
    return
  end

  pcall(vim.api.nvim_win_set_option, preview_win, "winblend", 15)

  -- 保存预览窗口和 buffer
  M._current_win = preview_win
  M._current_buf = preview_buf

  -- === 绑定按键（使用 callback）===
  local function map(mode, key, func)
    pcall(vim.api.nvim_buf_set_keymap, preview_buf, mode, key, "", {
      nowait = true,
      noremap = true,
      silent = true,
      callback = func,
    })
  end

  map("n", "<Enter>", function() M.accept() end)
  map("n", "<C-y>",   function() M.accept() end)
  map("n", "q",       function() M.close_preview() end)
  map("n", "<Esc>",   function() M.close_preview() end)
  map("i", "<Esc>",   function() M.close_preview() end)

  -- 确保预览窗口获得焦点（可选）
  pcall(vim.api.nvim_set_current_win, preview_win)
  pcall(vim.api.nvim_win_set_cursor, preview_win, { 1, 0 })
end

-- 插入到主buffer
function M.accept()
  local content = M._current_content
  if not content or content == "" then
    M.close_preview()
    return
  end

  -- === 关键：使用保存的主上下文 ===
  local main_win = M._main_win
  local main_buf = M._main_buf
  local main_cursor = M._main_cursor

  -- 清除上下文
  M._main_win = nil
  M._main_buf = nil
  M._main_cursor = nil

  if not main_win or not main_buf or not main_cursor then
    vim.notify("❌ 主上下文丢失，无法插入", vim.log.levels.ERROR)
    M.close_preview()
    return
  end

  if not pcall(vim.api.nvim_win_is_valid, main_win) then
    vim.notify("❌ 主窗口无效", vim.log.levels.ERROR)
    M.close_preview()
    return
  end

  if not pcall(vim.api.nvim_buf_is_valid, main_buf) then
    vim.notify("❌ 主 buffer 无效", vim.log.levels.ERROR)
    M.close_preview()
    return
  end

  -- 光标位置：row 是 1-indexed
  local row = main_cursor[1]  -- 插入到当前行之后

  -- 分割内容
  local lines = vim.split(content, "\n", { trimempty = true })

  -- 插入到主 buffer
  local success = pcall(vim.api.nvim_buf_set_lines, main_buf, row, row, false, lines)
  if success then
    -- 移动主窗口光标到插入末尾
    pcall(vim.api.nvim_win_set_cursor, main_win, { row + #lines, main_cursor[2] })
    vim.notify("代码已插入", vim.log.levels.INFO)
  else
    vim.notify("❌ 插入失败：目标 buffer 可能不可修改", vim.log.levels.ERROR)
  end

  M.close_preview()
end

-- 安全关闭预览
function M.close_preview()
  local win = M._current_win
  local buf = M._current_buf

  M._current_win = nil
  M._current_buf = nil
  M._current_content = ""

  -- 清除主上下文
  M._main_win = nil
  M._main_buf = nil
  M._main_cursor = nil

  if win and pcall(vim.api.nvim_win_is_valid, win) then
    pcall(vim.api.nvim_win_close, win, true)
  end

  -- buf 通常随 win 关闭自动删除
end

return M
