-- lua/lingma/ui.lua
-- UI 相关：显示建议、浮动窗口
local M = {}

function M.show_float(content)
  local lines = vim.split(content, "\n", { trimempty = true })
  if #lines == 0 then
    lines = { "" }
  end

  -- 创建无文件、无列表的临时 buffer
  local buf = vim.api.nvim_create_buf(false, true)
  if not buf then return end

  -- 填入内容
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  -- 计算窗口尺寸
  local width = math.max(vim.fn.strwidth(content), 30)
  local height = #lines

  -- 打开浮动窗口
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "cursor",
    width = width,
    height = height,
    row = 1,
    col = 0,
    style = "minimal",
    border = "rounded",
    noautocmd = true,
  })

  -- 检查窗口是否有效
  if not vim.api.nvim_win_is_valid(win) then
    return
  end

  -- 设置 winblend（即使 deprecated，旧版仍需这么用）
  pcall(vim.api.nvim_win_set_option, win, "winblend", 10)

  -- 保存当前窗口和 buffer，用于关闭
  M._current_win = win
  M._current_buf = buf

  -- 禁止修改
  vim.api.nvim_buf_set_option(buf, "modifiable", false)

  -- 绑定关闭快捷键
  vim.api.nvim_buf_set_keymap(buf, "n", "q", "<cmd>lua require('lingma.ui').close_float()<CR>", { silent = true, nowait = true })
  vim.api.nvim_buf_set_keymap(buf, "n", "<Esc>", "<cmd>lua require('lingma.ui').close_float()<CR>", { silent = true, nowait = true })
  vim.api.nvim_buf_set_keymap(buf, "i", "<Esc>", "<cmd>lua require('lingma.ui').close_float()<CR>", { silent = true, nowait = true })

  -- 可选：点击其他窗口自动关闭
  vim.api.nvim_create_autocmd("WinEnter", {
    buffer = buf,
    once = true,
    callback = function()
      if vim.api.nvim_get_current_win() ~= win then
        M.close_float()
      end
    end,
  })
end

-- 导出关闭函数
function M.close_float()
  local win = M._current_win
  local buf = M._current_buf

  if win and vim.api.nvim_win_is_valid(win) then
    pcall(vim.api.nvim_win_close, win, true)
  end

  if buf and vim.api.nvim_buf_is_valid(buf) then
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end

  M._current_win = nil
  M._current_buf = nil
end

-- 新增：将补全内容应用到当前文件
function M.apply_completion(content)
  -- 移除首尾空白
  content = vim.trim(content)

  -- 获取当前光标位置
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  -- 光标在第 row 行（1-indexed），我们要从 row+1 开始插入

  -- 按行分割
  local lines = vim.split(content, "\n", { trimempty = true })

  -- 如果返回的是完整函数（包含当前行），需要跳过第一行
  local current_line = vim.fn.getline(".")
  local first_line = lines[1] or ""

  local insert_lines = {}

  --  判断是否以当前行开头（即 AI 补全了整行）
  if first_line:match("^%s*" .. vim.pesc(current_line:match("^%s*(.*)"))) then
    -- 跳过第一行，从第二行开始插入
    for i = 2, #lines do
      table.insert(insert_lines, lines[i])
    end
  else
    -- 否则插入全部行
    insert_lines = lines
  end

  -- 过滤空行（可选）
  if #insert_lines == 0 then
    insert_lines = { "" }
  end

  -- 插入到当前行之后
  vim.api.nvim_buf_set_lines(0, row, row, false, insert_lines)

  -- 移动光标到插入内容的末尾
  vim.api.nvim_win_set_cursor(0, { row + #insert_lines, 0 })

  -- 关闭浮动窗口（如果存在）
  M.close_float()

  -- 提示用户
  vim.notify(" 代码已应用", vim.log.levels.INFO)
end

return M
