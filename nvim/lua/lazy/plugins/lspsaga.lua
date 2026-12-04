return {
    'nvimdev/lspsaga.nvim',
    event = "LspAttach",                   -- 只有真正用到 LSP 功能时才加载，保持启动速度
    opts = {
        -- 核心UI美化
        ui = {
            border = "rounded", -- 圆角边框，与 fzf-lua 统一
            devicon = true,
            title = true,
            expand = "",
            collapse = "",
            code_action = "💡", -- 代码行为图标
        },
        finder = {
            shorten_path = true,

        },
        -- 诊断（报错）配置
        diagnostic = {
            show_code_action = true,
            jump_num_shortcut = true,
            max_width = 0.8,  -- 设置浮窗最大宽度为屏幕 80%，解决长报错阅读
            max_height = 0.6, -- 设置最大高度
            text_hl_follow = true,
            border_follow = true,
            extend_can_list = true,
        },
        -- 悬浮窗配置
        hover = {
            max_width = 0.8,
            max_height = 0.6,
            open_link = 'gx',
        },
        -- 代码辅助
        lightbulb = {
            enable = true,
            sign = true,
            virtual_text = false, -- 建议关掉，避免视觉混乱
        },
        terminal = {
            layout = "float",
            keep_one = true,
        },
    },
    keys = {
        -- 1. 跳转并阅读报错 (核心专业功能)
        { "[e", "<cmd>Lspsaga diagnostic_jump_prev<CR>", desc = "上一个报错" },
        { "]e", "<cmd>Lspsaga diagnostic_jump_next<CR>", desc = "下一个报错" },

        -- 2. 悬浮阅读 (类似于 VSCode 的光标悬停)
        { "K", "<cmd>Lspsaga hover_doc<CR>", desc = "查看文档/长报错详情" },

        -- 3. 快速修复 (在弹窗里直接选修复方案)
        { "<leader>ca", "<cmd>Lspsaga code_action<CR>", desc = "代码修复建议" },

        -- 4. 查找定义/引用 (比原生更美的 UI)
        { "gd", "<cmd>Lspsaga finder def+ref+imp+tyd<CR>", desc = "show the definition/reference/implementation/type definition list" },

        -- 5. 符号大纲 (替代原本简陋的 tagbar)
        { "<leader>co", "<cmd>Lspsaga outline<CR>", desc = "查看代码结构" },

        -- 6. 浮窗终端 (可选)
        { "<A-t>", "<cmd>Lspsaga term_toggle<CR>", mode = { "n", "t" }, desc = "浮窗终端" },
        { "<ESC>", [[<C-\><C-n>]], mode = "t", desc = "exit insert mode" },
        { "<leader>sl", "<cmd>Lspsaga show_line_diagnostics<CR>", desc = "查看行诊断" },
        -- 像阅读文件一样查看当前 Buffer 所有报错（最适合长文本复制）
        { "<leader>sb", "<cmd>Lspsaga show_buf_diagnostics<CR>", desc = "查看 Buffer 诊断列表" }
    }
}
