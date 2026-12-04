return {
    "ibhagwan/fzf-lua",
    version = "0.7",
    lazy = "VeryLazy",
    keys = {
        { "<leader>ff", "<cmd>FzfLua files<cr>", desc = "查找文件" },
        { "<leader>fg", "<cmd>FzfLua live_grep<cr>", desc = "全局搜索" },
        { "<leader>fo", "<cmd>FzfLua oldfiles<cr>", desc = "最近打开" },
    },
    opts = function()
        local actions = require("fzf-lua.actions")
        local make_entry = require("fzf-lua.make_entry")

        local open_and_root = function(selected, opts)
            -- 1. 先执行默认打开动作
            actions.file_edit(selected, opts)
            if not selected or #selected == 0 then return end

            -- 2. 这里的 selected[1] 是原始字符串，
            -- 我们直接对其进行处理，避开 make_entry 可能存在的转义解析问题
            local raw_path = selected[1]
            -- 提取路径部分（处理 fzf 可能带有的图标或前缀）
            -- 如果你的 fzf 列表很干净，直接使用 raw_path 即可
            local entry = make_entry.file(raw_path, opts)
            local path = entry.path or entry[1] or raw_path

            -- 3. 【关键步骤】强制标准化路径
            -- 这一步会将所有的 \ 替换为 /，彻底解决 \u, \v, \t 等转义干扰
            local clean_path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))

            -- 4. 寻找根节点 (使用标准化后的路径作为起点)
            local root = vim.fs.root(clean_path, { ".git", "Makefile", "package.json", "CMakeLists.txt" })
            -- 确定最终 CD 目标
            local target_dir = root or vim.fs.dirname(clean_path)

            -- 5. 执行切换 (增加 pcall 保险)
            if target_dir then
                pcall(vim.api.nvim_set_current_dir, target_dir)
                -- 可选：打印一下确认
                -- vim.notify("Switched to: " .. target_dir)
            end
        end
        local switch_search_cwd = function(_, opts)
            local cmd = opts.__INFO.cmd -- 自动识别当前是 files 还是 live_grep
            local query = opts.__resume_data and opts.__resume_data.last_query or ""

            vim.ui.input({
                prompt = "Change search path > ",
                default = vim.fn.getcwd() .. "/",
                completion = "dir", -- 支持按 Tab 自动补全已知目录路径
            }, function(input)
                if not input or input == "" then return end
                local target = vim.fs.normalize(vim.fn.fnamemodify(input, ":p"))
                if vim.fn.isdirectory(target) == 1 then
                    -- 立刻以新目录重新打开搜索窗口，并保留已输入的搜索词
                    require("fzf-lua")[cmd]({ cwd = target, query = query })
                else
                    vim.notify("目录不存在: " .. target, vim.log.levels.WARN)
                end
            end)
        end
        
        return {
            multiprocess = true,
            sync = true, 
            -- fzf_bin = "D:/Code/Tools/fd/fzf.exe",
            oldfiles = { 
                file_icons = false,
                actions = {
                    ["default"] = open_and_root,
                }
            },
            buffers  = { 
                file_icons = false,
                actions = {
                    ["default"] = open_and_root,
                }
            },
            files = {
                fd_opts = "--color=never --type f --hidden --follow --exclude .git",
                file_icons = false,
                multiprocess = true,
                actions = {
                    ["default"] = open_and_root,
                    ["ctrl-g"] = switch_search_cwd,
                },
            },
            grep = {
                rg_opts = "--column --line-number --no-heading --color=always --smart-case --max-columns=512 -g '!.git/*' -e",
                actions = {
                    ["ctrl-g"] = switch_search_cwd,
                },
            },
            previewers = {
                builtin
            },
            fzf_opts = {
                ['--ansi'] = "",
                ['--layout'] = 'reverse',
                ['--tiebreak'] = 'index', -- 减少排序算法开销
                ["--cycle"] = "",
            },
            winopts = {
                border = "rounded",
                preview = {
                    border = "rounded",
                    scroll_up   = 'ctrl-b',
                    scroll_down = 'ctrl-f',
                },
            },
            keymap = {
                builtin = {
                    ["<M-p>"] = "toggle-preview-wrap",
                },
                fzf = {
 
                    ["ctrl-w"] = function()
                        -- 这里的 require("fzf-lua").win 对应你源码里看到的 module = "win"
                        require("fzf-lua").win.focus_preview()
                    end,

                    ["ctrl-u"] = "unix-line-discard",
                    ["ctrl-a"] = "beginning-of-line",
                    ["ctrl-e"] = "end-of-line",

                },
            },
        }
    end,
}
