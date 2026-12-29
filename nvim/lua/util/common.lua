local M = {}

function M.open_project_picker()
    local ok_hist, history = pcall(require, "project_nvim.utils.history")
    if not ok_hist then return end

    local projects = history.get_recent_projects()
    if #projects == 0 then
        vim.notify("No projects found", vim.log.levels.WARN)
        return
    end

    local bufnr = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, projects)

    local width = math.floor(vim.o.columns * 0.6)
    local height = math.floor(vim.o.lines * 0.4)
    local win_opts = {
        relative = "editor",
        width = width,
        height = height,
        row = math.floor((vim.o.lines - height) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        style = "minimal",
        border = "rounded",
        title = " Project Manager ",
        title_pos = "center",
    }

    local win = vim.api.nvim_open_win(bufnr, true, win_opts)
    vim.wo[win].cursorline = true

    -- 快捷键封装
    local function map(mode, key, callback)
        vim.keymap.set(mode, key, callback, { buffer = bufnr, silent = true })
    end

    -- 【确认选择】
    map("n", "<CR>", function()
        local line = vim.api.nvim_get_current_line()
        vim.api.nvim_win_close(win, true)
        if line ~= "" then
            vim.api.nvim_set_current_dir(line)
            pcall(function() require("persistence").load() end)
            vim.notify("󱉭  " .. line)
        end
    end)

    -- 【删除逻辑】修复 nil 错误，改用原生可靠的同步 confirm
    -- 【删除逻辑】直接操作物理文件并强制重置插件变量
    map("n", "<C-d>", function()
        local curr_line_idx = vim.api.nvim_win_get_cursor(win)[1]
        local path_to_del = vim.api.nvim_buf_get_lines(bufnr, curr_line_idx - 1, curr_line_idx, false)[1]

        if not path_to_del or path_to_del == "" then return end

        if vim.fn.confirm("Delete record?", "&Yes\n&No", 2) == 1 then
            -- 1. 彻底抹除插件内存缓存 (根据不同版本尝试可能的变量名)
            history.delete_project(path_to_del)
            history.recent_projects = nil -- 强制设为 nil，迫使插件下次调用时重新读盘

            -- 2. 暴力物理删除：直接修改持久化文件
            local history_path = vim.fn.stdpath("data") .. "/project_nvim/project_history"
            local f = io.open(history_path, "r")
            if f then
                local content = f:read("*all")
                f:close()
                -- 使用转义处理路径中的特殊字符，确保 gsub 匹配准确
                local escaped_path = path_to_del:gsub("[%-%.%+%*%?%^%$%(%)%%]", "%%%1")
                local new_content = content:gsub(escaped_path .. "\n", "")

                local wf = io.open(history_path, "w")
                if wf then
                    wf:write(new_content)
                    wf:close()
                end
            end

            -- 3. UI 实时反馈
            vim.api.nvim_buf_set_lines(bufnr, curr_line_idx - 1, curr_line_idx, false, {})

            -- 4. 修正光标
            local count = vim.api.nvim_buf_line_count(bufnr)
            if count == 0 then
                vim.api.nvim_win_close(win, true)
            elseif curr_line_idx > count then
                vim.api.nvim_win_set_cursor(win, { count, 0 })
            end

            local short_path = vim.fn.fnamemodify(path_to_del, ":~") -- 将路径缩短为 ~/.. 格式
            if #short_path > 40 then
                short_path = "..." .. string.sub(short_path, -37)
            end
            vim.notify("Physically deleted: " .. short_path)
        end
    end)

    map("n", "q", function() vim.api.nvim_win_close(win, true) end)
    map("n", "<Esc>", function() vim.api.nvim_win_close(win, true) end)
end

return M
