local M = {}

local ffi = require("ffi")

local state = {
    win = nil,
    buf = nil,
    items = {},
    current_idx = 1,
    is_active = false,
    last_ctrl_hit = 0,
    timer = nil,
    is_dirty = true,
    initialized = false,
    last_buffer = nil,
    is_processing = false,
    is_update_ui = false,
}

-- 1. 定义我们要调用的 C 函数
if not pcall(function() return ffi.C.GetAsyncKeyState end) then
    ffi.cdef[[
        short GetAsyncKeyState(int vKey);
    ]]
end

local M_input = {
    VK = {
        CTRL = 0x11,   -- 物理 Ctrl 键
        d = 0x44,      -- D 键
        TAB = 0x09     -- Tab 键
    },
    user32 = ffi.load("user32")
}

local CTRL_TAB = vim.api.nvim_replace_termcodes("<C-Tab>", true, true, true)
local CTRL_d = vim.api.nvim_replace_termcodes("<C-d>", true, true, true)
local CTRL_SHIFT_TAB = vim.api.nvim_replace_termcodes("<C-S-Tab>", true, true, true)

local last_frame_state = {}

-- 定义“电平”检测函数
function M_input.is_key_pressed(vKey)
    return bit.band(M_input.user32.GetAsyncKeyState(vKey), 0x8000) ~= 0
end

local function dump(t, indent)
    indent = indent or 0
    for k, v in pairs(t) do
        local formatting = string.rep("  ", indent) .. k .. ": "
        if type(v) == "table" then
            print(formatting)
            dump(v, indent + 1)
        else
            print(formatting .. tostring(v))
        end
    end
end

local function log(msg, level)
    local timestamp = os.date("%H:%M:%S")
    local prefix = "[BufferSwitcher " .. timestamp .. "] "
    -- 同时输出到 messages 和 notify
    print(prefix .. msg)
    if level == "ERROR" then
        vim.notify(prefix .. msg, vim.log.levels.ERROR)
    end
end

function open_window()
    state.is_update_ui = true
    local max_name_len = 0
    for _, item in ipairs(state.items) do
        max_name_len = math.max(max_name_len, #item.name)
    end
    local width = math.max(30, max_name_len + 15) -- 预留图标和前缀空间
    local height = #state.items

    state.previous_win = vim.api.nvim_get_current_win()

    -- 居中开启窗口
    state.win = vim.api.nvim_open_win(state.buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = (vim.o.lines - height) / 2 - 2, -- 稍微偏上，符合视觉重心
        col = (vim.o.columns - width) / 2,
        style = "minimal",
        border = "rounded", -- Neovide 下圆角非常丝滑
        title = " 󰕰 Buffers ",
        title_pos = "center",
    })
    
    -- 4. 窗口视觉微调
    vim.wo[state.win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder" -- 统一使用浮动窗口的高亮，保持风格一致
    vim.wo[state.win].winblend = 15 -- 略微透明，增加景深感
    vim.wo[state.win].cursorline = false -- 禁用系统光标行，我们自己渲染

    original_guicursor = vim.opt.guicursor:get()
    vim.opt.guicursor = "a:hor1-blinkon0"
    vim.api.nvim_create_autocmd("WinLeave", {
        buffer = state.buf,
        once = true,
        callback = function()
            if original_guicursor then
                vim.opt.guicursor = original_guicursor
                original_guicursor = nil -- 重置备份标记
            end
        end,
    })

    state.is_update_ui = false
end

local function hide_window()
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        -- 仅关闭窗口容器
        vim.api.nvim_win_close(state.win, true)
        state.win = nil -- 释放引用，但 state.buf 还在
    end
    
    -- 停止定时器，防止在隐藏状态下继续采样
    if state.timer then
        state.timer:stop()
    end

        -- 3. 精准回归：把焦点还给主窗口
    if state.previous_win and vim.api.nvim_win_is_valid(state.previous_win) then
        vim.api.nvim_set_current_win(state.previous_win)
    end
    
    state.is_active = false
end

local function get_file_info(filename)
    -- 1. 尝试直接找全局对象
    local icons_obj = _G.MiniIcons
    
    -- 2. 如果全局没有，尝试静默加载（不接返回值，防止拿回 true）
    if not icons_obj then
        pcall(require, "mini.icons")
        icons_obj = _G.MiniIcons
    end

    -- 3. 【核心修复】严格检查类型
    -- 如果 icons_obj 是 boolean (true)，这里会直接跳过，不会报错
    if type(icons_obj) == "table" and icons_obj.get ~= nil then
        -- 使用 pcall 保护 get 调用，防止文件名异常导致崩溃
        local ok, icon, hl = pcall(icons_obj.get, "file", filename)
        if ok and icon then
            return icon, hl
        end
    end

    -- 4. 降级方案：如果上面都失败了，直接返回默认值
    -- 这是为了保护你的 STM32 开发流程不被报错中断
    return "󰈚", "MiniIconsAzure" 
end

local function render_list()
    if not state.buf or not vim.api.nvim_buf_is_valid(state.buf) then return end
    
    local lines = {}
    local highlights = {} -- 收集高亮信息，统一应用，减少 API 调用次数

    for i, item in ipairs(state.items) do
        local is_selected = (i == state.current_idx)
        local icon, icon_hl = get_file_info(item.name)
        
        -- 视觉增强：选中项使用填充符号，未选中项使用空心或留白
        local prefix = is_selected and "▎ ➜ " or "    " 
        local line_text = string.format("%s %s  %s ", prefix, icon, item.name)
        table.insert(lines, line_text)

        -- 记录该行的高亮逻辑
        local line_idx = i - 1
        
        -- 1. 图标高亮 (计算偏移：prefix 的字节长度)
        local prefix_byte_len = #prefix
        local icon_byte_len = #icon
        if icon_hl then
            table.insert(highlights, { line_idx, icon_hl, prefix_byte_len + 1, prefix_byte_len + 1 + icon_byte_len })
        end

        -- 2. 选中行高亮 (使用更细腻的 PmenuSel 或 CursorLine)
        if is_selected then
            table.insert(highlights, { line_idx, "PmenuSel", 0, -1 })
            -- 也可以给选中的文件名加粗
            table.insert(highlights, { line_idx, "Bold", prefix_byte_len + icon_byte_len + 2, -1 })
        end
    end
    
    -- 原子化设置内容
    vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
    
    -- 清除旧高亮并应用新高亮
    vim.api.nvim_buf_clear_namespace(state.buf, -1, 0, -1)
    for _, hl in ipairs(highlights) do
        vim.api.nvim_buf_add_highlight(state.buf, -1, hl[2], hl[1], hl[3], hl[4])
    end
end

-- 3. 核心跳转
local function confirm_and_jump()
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        local target_buf = state.items[state.current_idx].id
        local main_wind = state.previous_win or vim.api.nvim_get_current_win()
        hide_window()

        if vim.api.nvim_buf_is_valid(target_buf) then
            vim.api.nvim_set_current_win(main_wind) -- 确保焦点回到主窗口
            vim.api.nvim_set_current_buf(target_buf)
        end
    end

end

local function delete_current_item()
    if #state.items == 0 then return end
    
    local target = state.items[state.current_idx]
    
    -- 1. 执行物理删除 (bdelete)
    -- 使用 pcall 防止该 buffer 已经被关闭或由于特殊原因无法关闭导致的崩溃
    local ok, err = pcall(vim.api.nvim_buf_delete, target.id, { force = false })
    
    if not ok then
        log("Delete failed: " .. tostring(err), "WARN")
        return
    end

    -- 2. 从内存列表移除
    table.remove(state.items, state.current_idx)

    -- 3. 修正指针 (防止溢出)
    if #state.items == 0 then
        -- 如果全删完了，直接关闭 UI
        hide_window()
        return
    end
    
    if state.current_idx > #state.items then
        state.current_idx = #state.items
    end

    -- 4. 重新渲染
    render_list() -- 复用 switch 的渲染逻辑，保持一致性
    log("Deleted buffer: " .. target.name, "DEBUG")
end

local function switch_select_buffer(is_forward)
    if #state.items == 0 then return end

    if is_forward then
        state.current_idx = state.current_idx % #state.items + 1
    else
        state.current_idx = (state.current_idx - 1 == 0) and #state.items or state.current_idx - 1
    end

    render_list()
end

local function sort_buffers_by_last_used(bufs)
    local current_buf = vim.api.nvim_get_current_buf()
    table.sort(bufs, function(a, b)
        if a.bufnr == current_buf then return true end
        if b.bufnr == current_buf then return false end

        local time_a = a.lastused or 0
        local time_b = b.lastused or 0
        
        if time_a ~= time_b then
            return time_a > time_b
        else
            return a.bufnr < b.bufnr
        end
    end)
end

local function refresh_buffers()
    state.items = {}
    local bufs = vim.fn.getbufinfo({ buflisted = 1 })

    -- 按最后使用时间排序
    sort_buffers_by_last_used(bufs)

    for _, b in ipairs(bufs) do
        -- :t 仅文件名, :. 相对当前目录的路径
        local raw_path = b.name ~= "" and vim.fn.fnamemodify(b.name, ":.") or ""
        local name = raw_path ~= "" and raw_path:match("([^/\\]+)/?$") or "[No Name]"
        
        table.insert(state.items, {
            id = b.bufnr,
            name = name,
            path = raw_path, -- 存储相对路径
        })

        if #state.items >= 8 then break end
    end

    if #state.items == 0 then
        vim.notify("No listed buffers", vim.log.levels.INFO)
        return false
    end

    if #state.items > 1 then
        state.current_idx = 2
    end

    return true
end

-- 2. 核心监测函数
local function start_key_monitor()
    state.is_active = true

    if state.is_dirty then 
        state.is_dirty = false
        if (not refresh_buffers()) then
            return
        end
    end
    if #state.items > 1 then
        state.current_idx = 2
    end
    open_window()
    render_list()

    vim.schedule(function()
        while state.is_active do
            -- 1. 物理检查 Ctrl 状态（决定是否关闭）
            if not M_input.is_key_pressed(M_input.VK.CTRL) then
                confirm_and_jump()
                break
            end

            -- 2. 检查是否有键盘字符输入 (non-blocking getchar)
            -- 0 表示不等待输入，立刻返回
            local ok, char = pcall(vim.fn.getcharstr, 0)
            if ok and char ~= "" and char ~= "\0" then
                -- 方案三的优势：Neovim 已经帮你过滤了重复的字符流
                if char == CTRL_TAB then
                    switch_select_buffer(true)
                elseif char == CTRL_d then
                    delete_current_item()
                elseif char == CTRL_SHIFT_TAB then
                    switch_select_buffer(false)
                end
            end

            -- 3. 性能平衡点：睡眠 10ms 
            -- 既保证了 Ctrl 释放的检测灵敏度，又不会让 CPU 空转
            vim.cmd("sleep 10m")
            
            -- 4. 强制刷新 UI，确保 render_list 的结果实时显示
            vim.cmd("redraw")
        end
    end)
end

local function buffer_setup()
    -- 创建缓冲区并配置
    if not state.buf or not vim.api.nvim_buf_is_valid(state.buf) then
        state.buf = vim.api.nvim_create_buf(false, true)
        vim.bo[state.buf].buftype = "nofile"
        vim.bo[state.buf].bufhidden = "hide"
        vim.bo[state.buf].swapfile = false
    end
end

function M.setup()
    local group = vim.api.nvim_create_augroup("BufferManager", { clear = true })
    vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete", "BufEnter", "DirChanged" }, {
        group = group,
        callback = function()
            if state.is_update_ui then return end
            state.is_dirty = true
        end,
    })

    buffer_setup()
    
    state.initialized = true
end

-- 5. 入口函数
function M.switch()
    if not state.initialized then 
        M.setup()
    end
    -- 启动 FFI 物理电平监测
    start_key_monitor()
end

return M