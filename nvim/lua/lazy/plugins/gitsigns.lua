return {
    "lewis6991/gitsigns.nvim",
    version = "v2.1.0",
    event = "VeryLazy", 
    opts = {
        signs = {
            add          = { text = '▎' }, -- 使用稍宽的线段
            change       = { text = '▎' },
            delete       = { text = '' }, -- 使用删除图标
            topdelete    = { text = '' },
            changedelete = { text = '▎' },
        },
        signcolumn = true,  -- 确保开启侧边栏
        numhl = true,       -- 只让行号变色，保持代码区干净
        -- word_diff = true,
    },
    keys = {
        { "gp", ":Gitsigns preview_hunk<CR>", desc = "Git 预览" },
        { "gf", ":Gitsigns diffthis<CR>", desc = "Git 分屏对比" },
        { "]c", ":Gitsigns next_hunk<CR>", desc = "下一处改动" },
        { "[c", ":Gitsigns prev_hunk<CR>", desc = "上一处改动" },
    },
}
