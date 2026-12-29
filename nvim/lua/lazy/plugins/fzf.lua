return {
    "ibhagwan/fzf-lua",
    dependencies = {
        -- 提供统一的高性能文件图标，同时可直接复用于你的 util/buffer.lua 弹窗
        { "nvim-mini/mini.icons", opts = {} },
    },
    cmd = "FzfLua",
    keys = {
        { "<leader>ff", "<cmd>FzfLua files<cr>", desc = "查找文件" },
        { "<leader>fg", "<cmd>FzfLua live_grep<cr>", desc = "全局搜索" },
        { "<leader>fo", "<cmd>FzfLua oldfiles<cr>", desc = "最近打开" },
        { "<leader>fb", "<cmd>FzfLua buffers<cr>", desc = "切换Buffer" },
        { "<leader>fw", "<cmd>FzfLua grep_cword<cr>", desc = "搜索当前词" },
        { "<leader>fr", "<cmd>FzfLua resume<cr>", desc = "恢复上次搜索" },
    },
    opts = function()
        local actions = require("fzf-lua.actions")
        local make_entry = require("fzf-lua.make_entry")

        -- 1. 工业级项目根标志：覆盖 Git、C/C++/STM32(CMake/Makefile/PlatformIO)、Rust、Go、Node、Python
        local root_markers = {
            ".git",
            "CMakeLists.txt",
            "Makefile",
            "platformio.ini",
            ".clangd",
            "compile_commands.json",
            "Cargo.toml",
            "go.mod",
            "package.json",
            "pyproject.toml",
        }

        -- 2. 打开文件并安全切换工作目录（兼容跨平台路径斜杠与异常文件保护）
        local open_and_root = function(selected, opts)
            actions.file_edit(selected, opts)
            if not selected or #selected == 0 then return end

            local entry = make_entry.file(selected[1], opts)
            local path = entry.path or entry[1] or selected[1]
            if not path or path == "" then return end

            local clean_path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
            local root = vim.fs.root(clean_path, root_markers)
            local target_dir = root or vim.fs.dirname(clean_path)

            if target_dir and vim.fn.isdirectory(target_dir) == 1 then
                pcall(vim.api.nvim_set_current_dir, target_dir)
            end
        end

        -- 3. 搜索期间按 <C-g> 动态切换目标目录并无缝保留当前搜索词
        local switch_search_cwd = function(_, opts)
            local cmd = opts.__INFO.cmd
            local query = opts.__resume_data and opts.__resume_data.last_query or ""

            vim.ui.input({
                prompt = "Search Directory > ",
                default = vim.fn.getcwd() .. "/",
                completion = "dir",
            }, function(input)
                if not input or input == "" then return end
                local target = vim.fs.normalize(vim.fn.fnamemodify(input, ":p"))
                if vim.fn.isdirectory(target) == 1 then
                    require("fzf-lua")[cmd]({ cwd = target, query = query })
                else
                    vim.notify("目录不存在: " .. target, vim.log.levels.WARN)
                end
            end)
        end

        -- 4. 统一排除的冗余目录（防止大仓库/误触家目录时扫爆内存）
        local ignore_dirs = {
            ".git",
            ".cache",
            ".local",
            "node_modules",
            ".venv",
            "build",
            "dist",
            "target",
        }

        local fd_excludes = table.concat(
            vim.tbl_map(function(d) return "--exclude " .. d end, ignore_dirs),
            " "
        )
        local rg_excludes = table.concat(
            vim.tbl_map(function(d) return string.format("-g '!%s/*'", d) end, ignore_dirs),
            " "
        )

        return {
            -- 官方推荐：通过 defaults 统一控制全局图标与进程模型
            defaults = {
                file_icons = "mini",
                git_icons = false,     -- 大型仓库关闭逐文件 git 状态查询，消除 I/O 瓶颈
                multiprocess = false,  -- 主进程批量调度，彻底杜绝无头子进程 FIFO 管道崩溃
            },
            winopts = {
                height = 0.85,
                width = 0.85,
                row = 0.35,
                col = 0.50,
                border = "rounded",
                preview = {
                    delay = 100,       -- 100ms 防抖：快速上下翻动列表时不阻塞 Treesitter 高亮
                    border = "rounded",
                    layout = "flex",   -- 宽屏左右分栏，窄屏自动切上下分栏
                    flip_columns = 120,
                    scroll_up = "ctrl-b",
                    scroll_down = "ctrl-f",
                },
            },
            files = {
                -- 搜索隐藏点文件（如 .clangd/.env），同时刻意去掉 --follow 防止符号链接死循环
                fd_opts = "--color=never --type f --hidden " .. fd_excludes,
            },
            grep = {
                -- 保留单行 512 字符截断，防止压缩 JS/JSON 或单片机超大日志刷爆界面
                rg_opts = "--column --line-number --no-heading --color=always --smart-case --max-columns=512 "
                    .. rg_excludes
                    .. " -e",
            },
            -- 深度合并动作（完整保留内置 ctrl-s 横分屏、ctrl-v 竖分屏、ctrl-t 新标签页）
            actions = {
                files = {
                    ["default"] = open_and_root,
                    ["ctrl-g"] = switch_search_cwd,
                },
            },
            fzf_opts = {
                ["--ansi"] = "",
                ["--layout"] = "reverse",
                ["--tiebreak"] = "index",
                ["--cycle"] = "",
                ["--info"] = "inline-right",
            },
            keymap = {
                builtin = {
                    ["<M-p>"] = "toggle-preview-wrap",
                },
                fzf = {
                    ["ctrl-w"] = function()
                        require("fzf-lua").win.focus_preview()
                    end,
                    ["ctrl-u"] = "unix-line-discard",
                    ["ctrl-a"] = "beginning-of-line",
                    ["ctrl-e"] = "end-of-line",
                    ["ctrl-q"] = "select-all+accept", -- 一键把所有匹配结果送入 Quickfix 列表批量修改
                },
            },
        }
    end,
}
