return {
    {
        "folke/noice.nvim",
        version = "v4.10.0",
        event = "VeryLazy",
        opts = {
            history = {
                -- 确保这里没有一个太严格的 filter 把 msg_show 给刷掉
                view = "split",
                opts = { enter = true, format = "details" },
                filter = {
                    any = {
                        { event = "notify" },
                        { error = true },
                        { warning = true },
                        { event = "msg_show" }, -- 确保历史记录包含这个事件
                        { event = "lsp", kind = "message" },
                    },
                },
            },
            routes = {
                {
                    -- 只要是消息（包括通知、LSP、警告、插件提示等）
                    filter = {
                        any = {
                            { event = "notify" },
                            { error = true },
                            { warning = true },

                            { event = "msg_show", kind = { "", "echo", "echomsg" } },
                            { event = "lsp", kind = "message" },
                        },
                    },
                    view = "notify",   -- 全部通过 nvim-notify 弹出
                    opts = { 
                        history = true,  -- 全部存入 noice 历史
                        skip = false,     -- 绝不跳过
                        message = function(msg)
                            if #msg > 80 then
                            -- 保留头部 30 字符和尾部 40 字符，中间用 ... 替代
                            return string.sub(msg, 1, 30) .. "..." .. string.sub(msg, -40)
                            end
                            return msg
                        end,
                    },
                },
            },
            lsp = {
                -- 如果你觉得 LSP 提示太花哨，可以禁用它，保留原生的或由 fzf 处理
                override = {
                    ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
                    ["vim.lsp.util.stylize_markdown"] = true,
                    ["cmp.entry.get_documentation"] = true,
                },
                hover = { enabled = true },
                signature = { enabled = true },
                progress = {
                    enabled = true,
                    format = "lsp_progress", -- 使用美化过的格式
                },
            },
            -- notify = { enabled = true, view = "notify" },
            views = {
                cmdline_popup = {
                    border = { style = "rounded" },
                    win_options = {
                        winblend = 20, -- 保持你统一的 15% 透明度
                    },
                },

            },
            presets = {
                bottom_search = false,    -- 搜索框也悬浮
                command_palette = true,   -- 命令输入框居中
                long_message_to_split = true, -- 长消息自动分屏，不弹窗
                lsp_doc_border = true,
                inc_rename = true,
            },
        },
    },
    {
        "rcarriga/nvim-notify",
        version = "v3.15.0",
        event = "VeryLazy",
        opts = {
            stages = "slide",
            timeout = 3000,
            max_height = function()
                return math.floor(vim.o.lines * 0.75)
            end,
            top_down = true,
            render = "compact",
            on_open = function(win)
                vim.api.nvim_win_set_config(win, { focusable = false }) -- 禁止通知窗口获取焦点
            end,
            max_width = 80,
            fps = 120,
        },
        config = function(_, opts)
            local notify = require("notify")
            notify.setup(opts)
            vim.notify = notify
        end,
    }
}
