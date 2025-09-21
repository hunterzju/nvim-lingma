-- lua/lingma/init.lua
-- 插件主入口

local core = require("lingma.core")
local ui = require("lingma.ui")

local M = {}

--- 设置插件选项
function M.setup(opts)
  opts = opts or {}
  core.api_key = opts.api_key
  core.model = opts.model or core.model

  vim.keymap.set("i", "<C-j>", function()
    M.complete_and_apply()
  end, { desc = "AI 补全并应用代码" })

  vim.keymap.set("n", "<leader>ca", function()
    M.complete_and_apply()
  end, { desc = "AI 补全并应用代码" })

  vim.keymap.set("n", "<leader>cp", function()
    M.preview_completion()
  end, { desc = "AI 预览补全代码" })

  vim.notify("通义灵码插件已加载", vim.log.levels.INFO)
end

--- 请求代码补全
function M.complete()
  local line = vim.fn.getline(".")
  local messages = {
    {
      role = "system",
      content = "你是一个编程助手，请补全以下代码，只返回代码，不要解释或添加注释。",
    },
    {
      role = "user",
      content = line,
    }
  }

  core.request_completion(messages, function(result, err)
    if err then
      vim.notify("❌ 补全失败: " .. err, vim.log.levels.ERROR)
    else
      ui.show_float(result)
    end
  end)
end

--- 为选中代码生成注释
function M.add_comment()
  local lines = vim.fn.getline("'<", "'>")
  local code = table.concat(lines, "\n")
  local messages = {
    {
      role = "system",
      content = "你是一个编程助手，请为以下代码生成中文注释，保持原有代码结构，不要修改代码逻辑。",
    },
    {
      role = "user",
      content = code,
    }
  }

  core.request_completion(messages, function(result, err)
    if err then
      vim.notify("❌ 注释生成失败: " .. err, vim.log.levels.ERROR)
    else
      ui.show_float(result)
    end
  end)
end

-- 请求补全并应用
function M.complete_and_apply()
  local line = vim.fn.getline(".")
  local messages = {
    {
      role = "system",
      content = "你是一个代码助手，请补全以下代码。只返回代码，不要解释。",
    },
    {
      role = "user",
      content = line,
    }
  }

  core.request_completion(messages, function(result, err)
    if err then
      vim.notify("❌ 补全失败: " .. err, vim.log.levels.ERROR)
    else
      ui.apply_completion(result)  -- 应用到文件
    end
  end)
end

-- 保留 show_float 用于预览
function M.preview_completion()
  local line = vim.fn.getline(".")
  local messages = {
    {
      role = "system",
      content = "请补全以下代码，只返回代码。",
    },
    {
      role = "user",
      content = line,
    }
  }

  core.request_completion(messages, function(result, err)
    if err then
      vim.notify("❌ 预览失败: " .. err, vim.log.levels.ERROR)
    else
      ui.show_float(result)
    end
  end)
end

return M
