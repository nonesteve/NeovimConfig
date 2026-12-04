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
-- -- ---------- 插件 SNAKCS ---------- ---
-- -- --- Snacks 终端管理 ---
-- map("n", "<leader>tt", function() Snacks.terminal.toggle() end, { desc = "切换悬浮终端" })
-- map("t", "<leader>tt", function() Snacks.terminal.toggle() end, { desc = "切换悬浮终端" })
-- map("n", "<leader>tg", function() Snacks.lazygit() end, { desc = "打开 Lazygit" })
-- -- --- Snacks 优雅删除 Buffer ---
-- map("n", "<leader>q", function() Snacks.bufdelete() end, { desc = "关闭当前文件" })
-- -- --- Snacks 快速切换 Buffer ---
-- map("n", "<C-Tab>", function() require("snacks").picker.buffers() end, { desc = "快速切换 Buffer" })
-- -- --- Snacks 侧边栏 ---
-- map("n", "<leader>e", function() Snacks.explorer() end, { desc = "open File Explorer" })
-- -- 跳转到当前作用域的顶部 (例如函数的 local function ...)
-- map({ "n", "x" }, "[D:\Apps\WezTermD:\Apps\WezTermD:\Apps\WezTermD:\Apps\WezTermD:\Apps\WezTermD:\Apps\WezTermD:\Apps\WezTermD:\Apps\WezTerm[", function() Snacks.scope.jump() end, { desc = "跳转到作用域顶部" })
-- -- 跳转到当前作用域的底部 (例如函数的 end)
-- map({ "n", "x" }, "]]", function() Snacks.scope.jump({ bottom = true }) end, { desc = "跳转到作用域底部" })
-- -- 查看当前文件所有的作用域结构（类似面包屑导航或大纲）
-- map("n", "<leader>ss", function()
--     Snacks.picker.lines({
--         layout = { preset = "vscode" },
--         -- 只搜索当前作用域内的行，或者按作用域过滤
--     })
-- end, { desc = "作用域搜索" })
-- -- --- Snacks 通知历史 ---
-- map("n", "<leader>un", function() Snacks.notifier.show_history() end, { desc = "查看通知历史" })
-- -- --- Snacks 变量跳转 (光标下相同单词) ---
-- map("n", "<M-n>", function() Snacks.words.jump(vim.v.count1) end, { desc = "下一个变量引用" })
-- map("n", "<M-p>", function() Snacks.words.jump(-vim.v.count1) end, { desc = "上一个变量引用" })

-- ---------- 插件 FLASH ---------- ---
-- s: 基础跳转，按下后输入字符，屏幕出现标签
-- map({ "n", "x", "o" }, "s", function() require("flash").jump() end, { desc = "Flash 跳转" })
-- -- S: Treesitter 模式，一键选中函数、判断块、循环体
-- map({ "n", "x", "o" }, "S", function() require("flash").treesitter() end, { desc = "Flash 节点选择" })
-- -- r: 远程操作（非常高级），比如 yank 一个远处的单词而不需要跳过去再跳回来
-- map("o", "r", function() require("flash").remote() end, { desc = "远程操作" })
-- -- R: 搜索跳转，对当前的搜索结果进行快速标签化
-- map({ "o", "x" }, "R", function() require("flash").treesitter_search() end, { desc = "搜索跳转" })
