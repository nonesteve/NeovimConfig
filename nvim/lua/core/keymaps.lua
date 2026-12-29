local map = vim.keymap.set;

-- ---------- 视觉模式 ---------- ---
-- 单行或多行移动
map("n", "<Esc>", "<cmd>nohlsearch<CR><Esc>", { desc = "取消高亮" })
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "下移选中文本" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "上移选中文本" })
-- 2. 连续缩进
map("v", "<", "<gv")
map("v", ">", ">gv")
map("n", "Y", "y$", { desc = "复制到行尾" })


-- ---------- 窗口跳转 ---------- ---
-- 在代码窗口（Normal 模式）下的跳转
map("n", "<C-h>", "<C-w>h", { desc = "跳到左边窗口" })
map("n", "<C-j>", "<C-w>j", { desc = "跳到下边窗口" })
map("n", "<C-k>", "<C-w>k", { desc = "跳到上边窗口" })
map("n", "<C-l>", "<C-w>l", { desc = "跳到右边窗口" })
-- 在终端窗口（Terminal 模式）下的跳转
-- 逻辑：先触发 <C-\><C-n> 退出插入状态，再执行窗口跳转
-- map("t", "<C-h>", [[<C-\><C-n><C-w>h]], { desc = "从终端跳到左边" })
-- map("t", "<C-j>", [[<C-\><C-n><C-w>j]], { desc = "从终端跳到下边" })
-- map("t", "<C-k>", [[<C-\><C-n><C-w>k]], { desc = "从终端跳到上边" })
-- map("t", "<C-l>", [[<C-\><C-n><C-w>l]], { desc = "从终端跳到右边" })


-- ---------- 视觉模式 ---------- ---
-- 窗口管理
map("n", "<leader>wv", "<C-w>v", { desc = "纵向分屏" })
map("n", "<leader>wh", "<C-w>s", { desc = "横向分屏" })
map("n", "<leader>wc", "<C-w>c", { desc = "关闭当前窗口" })

-- ---------- 插件 LSP-CONFGI ---------- ---
-- map("n", "gd", "<cmd>FzfLua lsp_definitions<cr>", { desc = "转到定义" })
-- map("n", "gr", "<cmd>FzfLua lsp_references<cr>", { desc = "查找引用" })
-- map("n", "gi", "<cmd>FzfLua lsp_implementations<cr>", { desc = "查找实现" })
-- map("n", "<leader>ca", "<cmd>FzfLua lsp_code_actions<cr>", { desc = "代码操作" })
-- map("n", "<leader>ds", "<cmd>FzfLua lsp_document_symbols<cr>", { desc = "文档符号" })
-- map("n", "<leader>da", "<cmd>FzfLua lsp_document_diagnostics<cr>", { desc = "文档诊断" })

-- map("n", "K", vim.lsp.buf.hover, { desc = "悬浮文档" })
-- map("n", "gD", vim.lsp.buf.declaration, { desc = "跳转声明" })
map({ "n", "v" }, "<M-L>", function() vim.cmd("normal! magggqG`a") end, { desc = "格式化代码" })

-- ---------- 插件 INC-RENAME ---------- ---
map("n", "<leader>rn", function()
    return ":IncRename " .. vim.fn.expand("<cword>")
end, { expr = true, desc = "实时重命名" })

-- ---------- 插件 FZF-LUA ---------- ---
--由于初始化问题，转移到fzf.lua中

-- ---------- 插件 OIL-LUA ---------- ---
vim.keymap.set("n", "-", "<CMD>Oil --float<CR>", { desc = "打开所在目录" })

-- ---------- 插件 Noice/Notify ---------- ---
-- 查看最近的消息历史 (通过 Noice)
vim.keymap.set("n", "<leader>fm", function()
  require("fzf-lua").messages({
    preview_opts = "right:50%:wrap",
  })
end, { desc = "使用 fzf 大段检索历史消息" })
vim.keymap.set("n", "<leader>na", "<cmd>Noice fzf<CR>", { desc = "fzf 搜索所有通知" })
vim.keymap.set("n", "<leader>nm", "<cmd>Noice split<CR>", { desc = "在大窗口查看完整报错" })
-- 消除所有当前的通知/弹窗
vim.keymap.set("n", "<leader>nc", function()
    vim.cmd("Noice dismiss")
    vim.cmd("messages clear")
    local manager = require("noice.message.manager")
    manager._messages = {}
    manager._history = {}
end, { desc = "清空所有通知历史" })
-- vim.keymap.set("n", "<leader>nd", function() require("notify").dismiss({ silent = true, pending = true }) end, { desc = "清除所有通知弹窗" })

-- ---------- Project Mnagement ---------- ---
map("n", "<leader>pa", 
function()
    local history = require("project_nvim.utils.history")
    local cwd = vim.fn.getcwd()
    table.insert(history.session_projects, cwd)
    vim.notify("Project Saved: " .. cwd)
end, { desc = "将当前目录加入项目列表" })
map("n", "<leader>fp", function() require("util.common").open_project_picker() end, { desc = "搜索项目列表" })

-- ---------- Buffer Mnagement ---------- ---
map("n", "<C-Tab>", function() require("util.buffer").switch() end, { desc = "切换buffer" })

-- ---------- deletion operate optimise ---------- ---
-- 纯删除操作默认进入黑洞寄存器 ("_)，不污染剪贴板，也不触发 wl-copy 阻塞
map({ "n", "v" }, "x", '"_x', { noremap = true, silent = true })
map({ "n", "v" }, "X", '"_X', { noremap = true, silent = true })
map({ "n", "v" }, "c", '"_c', { noremap = true, silent = true })
map({ "n", "v" }, "C", '"_C', { noremap = true, silent = true })
-- Visual 模式下粘贴不覆盖剪贴板
map("x", "p", '"_dP', { noremap = true, silent = true })
-- 自动换行切换
map("x", "p", '"_dP', { noremap = true, silent = true })
vim.opt.linebreak = true
map("n", "<A-p>", function()
  vim.wo.wrap = not vim.wo.wrap
end, { desc = "Toggle Word Wrap" })
