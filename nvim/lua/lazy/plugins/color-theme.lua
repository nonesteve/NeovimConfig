return {
    "sainnhe/everforest",
    commit = "85a86eb62409e3ec88713bff3d1b9d7374e112e4",
    lazy = false,
    priority = 1000,
    config = function()
        -- 对比度：'medium'（最护眼平衡，想要更深森林绿底色可改为 'hard'）
        vim.g.everforest_background = "medium"
        -- 开启编译缓存，保持极速启动
        vim.g.everforest_better_performance = 1
        vim.g.everforest_enable_italic = 1

        -- 针对 C/C++ (clangd) 语义高亮定制高辨识度配色（适配 Everforest 森林色板）
        vim.api.nvim_create_autocmd("ColorScheme", {
            pattern = "everforest",
            callback = function()
                -- 1. 普通局部变量：温润米白 (#d3c6aa)
                vim.api.nvim_set_hl(0, "@lsp.type.variable", { fg = "#d3c6aa" })

                -- 2. 类成员变量：清透水青/薄荷蓝绿 + 斜体（与米白形成清晰色差+字形差）
                vim.api.nvim_set_hl(0, "@lsp.type.property", { fg = "#83c092", italic = true })
                vim.api.nvim_set_hl(0, "@variable.member", { fg = "#83c092", italic = true })

                -- 3. 函数参数：暖杏橘色 (#e69875)
                vim.api.nvim_set_hl(0, "@lsp.type.parameter", { fg = "#e69875" })

                -- 4. 全局变量：暖琥珀黄 + 下划线 (#dbbc7f)
                vim.api.nvim_set_hl(0, "@lsp.mod.global", { fg = "#dbbc7f", underline = true })

                -- 5. 宏定义与宏调用：柔珊瑚红 + 加粗 (#e67e80)
                vim.api.nvim_set_hl(0, "@lsp.type.macro", { fg = "#e67e80", bold = true })

                -- 6. const 只读常量：浅天青蓝 (#7fbbb3)
                vim.api.nvim_set_hl(0, "@lsp.mod.readonly", { fg = "#7fbbb3" })
            end,
        })

        vim.cmd.colorscheme("everforest")
    end,
}