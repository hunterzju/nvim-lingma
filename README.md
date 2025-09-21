# nvim-lingma

> Neovim 插件：使用 **通义千问（Qwen）API** 实现类似“通义灵码”的 AI 编程辅助功能。

通过调用阿里云通义千问 API，在 Neovim 中实现：
- 代码补全
- 注释生成
- 错误解释（待扩展）
- 代码翻译（待扩展）


## 安装

使用 [lazy.nvim](https://github.com/folke/lazy.nvim)：

```lua
{
  "hunterzju/nvim-lingma",
  config = function()
    require("lingma").setup({
      api_key = "sk-xxxxx",  -- 替换为你的 DashScope API Key
      model = "qwen3-coder-plus",   -- 可选: qwen-plus, qwen-max
    })
  end
}
