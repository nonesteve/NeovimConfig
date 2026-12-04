return {
    "stevearc/oil.nvim",
    version = "v2.15.0",
    cmd = "Oil",
    opts = {
        -- 默认设置
        default_file_explorer = true,
        -- 删掉文件时是否弹出确认
        skip_confirm_for_simple_edits = true,
        -- 界面显示设置
        view_options = {
            update_cwd = true,
            -- 显示隐藏文件
            show_hidden = true,
            -- 判断哪些文件是隐藏的
            is_hidden_file = function(name, bufnr)
                return vim.startswith(name, ".")
            end,
        },
        -- 窗口设置 (如果你喜欢悬浮窗风格，可以取消下面的注释)
        float = {
            border = "rounded",
            max_height = 0.70,
            max_width = 0.80,
            win_options = {
                winblend = 20, -- 开启透明度
            },
        },

        delete_to_trash = true,

        -- 核心按键映射
        keymaps = {
            ["?"]     = "actions.show_help",
            ["<CR>"]  = "actions.select",         -- 回车打开文件
            ["]"]     = { callback = "actions.select", nowait = true },
            ["["]     = { callback = "actions.parent", nowait = true },
            ["<C-h>"] = "actions.select_vsplit",  -- 垂直分屏打开
            ["<C-v>"] = "actions.select_split",   -- 水平分屏打开
            ["<C-t>"] = "actions.select_tab",     -- 新 Tab 打开
            ["<C-p>"] = "actions.preview",        -- 预览内容
            ["<ESC>"] = "actions.close",          -- 关闭 oil
            ["."]     = "actions.cd",             -- 跳转到当前路径
            ["-"]     = "actions.open_cwd",       -- 打开当前工作目录 (CWD)
            ["gs"]    = "actions.change_sort",    -- 更改排序方式
            ["gx"]    = "actions.open_external",  -- 用系统默认程序打开 (比如图片)
            ["g."]    = "actions.toggle_hidden",  -- 开关隐藏文件显示
        },
    },
}
