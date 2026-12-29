local M = {}

local ns_id = vim.api.nvim_create_namespace("BufferSwitcher")

local state = {
    win = nil,
    buf = nil,
    items = {},
    current_idx = 1,
    is_active = false,
    timer = nil,
    is_dirty = false,
    initialized = false,
    previous_win = nil,
}

local is_windows = vim.fn.has("win32") == 1
local is_wsl = vim.fn.has("wsl") == 1
local is_linux = (vim.fn.has("unix") == 1) and not is_wsl and (vim.fn.has("mac") == 0)

local M_input = {
    VK = {
        CTRL  = { win = 0x11, x11 = { 37, 105 }, evdev = { 29, 97 } },
        SHIFT = { win = 0x10, x11 = { 50, 62 },  evdev = { 42, 54 } },
        d     = { win = 0x44, x11 = { 40 },      evdev = { 32 } },
        TAB   = { win = 0x09, x11 = { 23 },      evdev = { 15 } },
    },
    user32 = nil,
    x11 = nil,
    x11_dpy = nil,
    bg_job = nil,
    daemon_job = nil,
    key_pressed = false,
    ctrl_held = false,
    shift_held = false,
}

local ffi = require("ffi")

if is_windows then
    if not pcall(function() return ffi.C.GetAsyncKeyState end) then
        ffi.cdef [[
            short GetAsyncKeyState(int vKey);
        ]]
    end
    local ok, lib = pcall(ffi.load, "user32")
    if ok then
        M_input.user32 = lib
    end
elseif is_linux and vim.env.DISPLAY and not vim.env.WAYLAND_DISPLAY and vim.env.XDG_SESSION_TYPE ~= "wayland" then
    if not pcall(function() return ffi.C.XOpenDisplay end) then
        ffi.cdef [[
            typedef struct _XDisplay Display;
            Display *XOpenDisplay(const char *display_name);
            int XCloseDisplay(Display *display);
            int XQueryKeymap(Display *display, char keys_return[32]);
        ]]
    end
    local ok, lib = pcall(ffi.load, "X11")
    if ok then
        local dpy = lib.XOpenDisplay(nil)
        if dpy ~= nil then
            M_input.x11 = lib
            M_input.x11_dpy = dpy
        end
    end
end

function M_input.start_daemon()
    if not is_linux or M_input.x11_dpy or M_input.daemon_job then return end

    local py = [[
import glob, struct, select, sys, signal
signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
signal.signal(signal.SIGINT, lambda *_: sys.exit(0))

ctrl_codes = {29, 97}
shift_codes = {42, 54}
fds = []
for p in glob.glob('/dev/input/event*'):
    try: fds.append(open(p, 'rb', buffering=0))
    except: pass

ctrl_held = set()
shift_held = set()
last_state = None

while fds:
    r, _, _ = select.select(fds, [], [])
    for f in r:
        try:
            data = f.read(24)
        except:
            continue
        if len(data) == 24:
            _, _, ev_type, code, val = struct.unpack('@llHHi', data)
            if ev_type == 1:
                if code in ctrl_codes:
                    if val in (1, 2): ctrl_held.add(code)
                    elif val == 0: ctrl_held.discard(code)
                elif code in shift_codes:
                    if val in (1, 2): shift_held.add(code)
                    elif val == 0: shift_held.discard(code)
                cur = ('1' if ctrl_held else '0') + ('1' if shift_held else '0')
                if cur != last_state:
                    last_state = cur
                    try:
                        sys.stdout.write(cur + '\n')
                        sys.stdout.flush()
                    except BrokenPipeError:
                        sys.exit(0)
]]
    M_input.daemon_job = vim.fn.jobstart({ "python3", "-c", py }, {
        detach = true,
        stdout_buffered = false,
        on_stdout = function(_, data)
            for _, raw in ipairs(data) do
                local line = raw:gsub("%s+", "")
                if #line == 2 then
                    M_input.ctrl_held = (line:sub(1, 1) == "1")
                    M_input.shift_held = (line:sub(2, 2) == "1")
                end
            end
        end,
        on_exit = function()
            M_input.daemon_job = nil
            M_input.ctrl_held = false
            M_input.shift_held = false
        end,
    })
end

function M_input.start(initial_key)
    M_input.stop()
    M_input.key_pressed = true
    if not initial_key then return end

    if is_wsl then
        local exe_path = "/mnt/d/Code/Tools/fd/keycheck.exe"
        local cmd
        if vim.fn.executable(exe_path) == 1 then
            cmd = { exe_path, tostring(initial_key.win) }
        else
            local ps = string.format([[
                Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public class K { [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey); }'
                while (([K]::GetAsyncKeyState(%d) -band 0x8000) -ne 0) { Start-Sleep -Milliseconds 10 }
            ]], initial_key.win)
            cmd = { "powershell.exe", "-NoProfile", "-NonInteractive", "-Command", ps }
        end

        M_input.bg_job = vim.fn.jobstart(cmd, {
            detach = true,
            on_exit = function()
                M_input.key_pressed = false
            end,
        })
    elseif is_linux and not M_input.x11_dpy then
        M_input.start_daemon()
    end
end

function M_input.is_key_pressed(key)
    if not key then return false end

    if is_windows and M_input.user32 then
        return bit.band(M_input.user32.GetAsyncKeyState(key.win), 0x8000) ~= 0
    end

    if is_linux and M_input.x11_dpy and key.x11 then
        local keys = ffi.new("char[32]")
        M_input.x11.XQueryKeymap(M_input.x11_dpy, keys)
        for _, kc in ipairs(key.x11) do
            local byte_idx = math.floor(kc / 8)
            local bit_mask = bit.lshift(1, kc % 8)
            if bit.band(keys[byte_idx], bit_mask) ~= 0 then
                return true
            end
        end
        return false
    end

    if is_linux and not M_input.x11_dpy then
        if key == M_input.VK.CTRL then
            return M_input.ctrl_held
        elseif key == M_input.VK.SHIFT then
            return M_input.shift_held
        end
    end

    return M_input.key_pressed
end

function M_input.stop()
    if M_input.bg_job then
        pcall(vim.fn.jobstop, M_input.bg_job)
        M_input.bg_job = nil
    end
    M_input.key_pressed = false
end

local TAB = vim.api.nvim_replace_termcodes("<Tab>", true, true, true)
local SHIFT_TAB = vim.api.nvim_replace_termcodes("<S-Tab>", true, true, true)
local CTRL_TAB = vim.api.nvim_replace_termcodes("<C-Tab>", true, true, true)
local CTRL_d = vim.api.nvim_replace_termcodes("<C-d>", true, true, true)
local CTRL_SHIFT_TAB = vim.api.nvim_replace_termcodes("<C-S-Tab>", true, true, true)
local ENTER = vim.api.nvim_replace_termcodes("<CR>", true, true, true)
local ESC = vim.api.nvim_replace_termcodes("<Esc>", true, true, true)

local original_guicursor = nil

local function log(msg, level)
    local prefix = "[BufferSwitcher " .. os.date("%H:%M:%S") .. "] "
    if level == "ERROR" then
        vim.notify(prefix .. msg, vim.log.levels.ERROR)
    elseif level == "WARN" then
        vim.notify(prefix .. msg, vim.log.levels.WARN)
    end
end

local function stop_timer()
    if state.timer then
        if not state.timer:is_closing() then
            state.timer:stop()
            state.timer:close()
        end
        state.timer = nil
    end
end

local function open_window()
    local max_name_len = 0
    for _, item in ipairs(state.items) do
        max_name_len = math.max(max_name_len, #item.name)
    end

    local max_w = math.max(20, vim.o.columns - 4)
    local max_h = math.max(1, vim.o.lines - 4)
    local width = math.min(max_w, math.max(30, max_name_len + 15))
    local height = math.min(max_h, #state.items)
    local row = math.max(1, math.floor((vim.o.lines - height) / 2 - 2))
    local col = math.max(0, math.floor((vim.o.columns - width) / 2))

    state.previous_win = vim.api.nvim_get_current_win()

    state.win = vim.api.nvim_open_win(state.buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = row,
        col = col,
        style = "minimal",
        border = "rounded",
        title = "    Buffers ",
        title_pos = "center",
    })

    vim.wo[state.win].winhighlight = "Normal:NormalFloat,FloatBorder:FloatBorder"
    vim.wo[state.win].winblend = 15
    vim.wo[state.win].cursorline = false

    original_guicursor = vim.opt.guicursor:get()
    vim.opt.guicursor = "a:hor1-blinkon0"
    vim.api.nvim_create_autocmd("WinLeave", {
        buffer = state.buf,
        once = true,
        callback = function()
            if original_guicursor then
                vim.opt.guicursor = original_guicursor
                original_guicursor = nil
            end
        end,
    })
end

local function hide_window()
    stop_timer()
    M_input.stop()

    if state.win and vim.api.nvim_win_is_valid(state.win) then
        vim.api.nvim_win_close(state.win, true)
        state.win = nil
    end

    if state.previous_win and vim.api.nvim_win_is_valid(state.previous_win) then
        vim.api.nvim_set_current_win(state.previous_win)
    end

    state.is_active = false
end

local function get_file_info(filename)
    local icons_obj = _G.MiniIcons
    if not icons_obj then
        pcall(require, "mini.icons")
        icons_obj = _G.MiniIcons
    end

    if type(icons_obj) == "table" and icons_obj.get ~= nil then
        local ok, icon, hl = pcall(icons_obj.get, "file", filename)
        if ok and icon then
            return icon, hl
        end
    end

    return "  ", "MiniIconsAzure"
end

local function render_list()
    if not state.buf or not vim.api.nvim_buf_is_valid(state.buf) then return end

    local lines = {}
    local highlights = {}

    for i, item in ipairs(state.items) do
        local is_selected = (i == state.current_idx)
        local icon, icon_hl = get_file_info(item.name)

        local prefix = is_selected and "▎ ➜ " or "    "
        local line_text = string.format("%s %s  %s ", prefix, icon, item.name)
        table.insert(lines, line_text)

        local line_idx = i - 1
        local prefix_byte_len = #prefix
        local icon_byte_len = #icon

        if icon_hl then
            table.insert(highlights, { line_idx, icon_hl, prefix_byte_len + 1, prefix_byte_len + 1 + icon_byte_len })
        end

        if is_selected then
            table.insert(highlights, { line_idx, "PmenuSel", 0, -1 })
            table.insert(highlights, { line_idx, "Bold", prefix_byte_len + icon_byte_len + 2, -1 })
        end
    end

    vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
    vim.api.nvim_buf_clear_namespace(state.buf, ns_id, 0, -1)
    for _, hl in ipairs(highlights) do
        vim.api.nvim_buf_add_highlight(state.buf, ns_id, hl[2], hl[1], hl[3], hl[4])
    end

    vim.cmd("redraw")
end

local function confirm_and_jump()
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        local target_item = state.items[state.current_idx]
        local target_buf = target_item and target_item.bufnr
        local main_wind = state.previous_win or vim.api.nvim_get_current_win()
        hide_window()

        if target_buf and vim.api.nvim_buf_is_valid(target_buf) then
            vim.api.nvim_set_current_win(main_wind)
            vim.api.nvim_set_current_buf(target_buf)
        end
    end
end

local function delete_current_item()
    if #state.items == 0 then return end

    local target = state.items[state.current_idx]
    if vim.api.nvim_get_option_value("modified", { buf = target.bufnr }) then
        log("Delete failed: Buffer has unsaved changes", "WARN")
        return
    end

    local ok, err = pcall(vim.api.nvim_buf_delete, target.bufnr, { force = false })
    if not ok then
        log("Delete failed: " .. tostring(err), "WARN")
        return
    end

    table.remove(state.items, state.current_idx)
    if #state.items == 0 then
        hide_window()
        return
    end

    if state.current_idx > #state.items then
        state.current_idx = #state.items
    end
    render_list()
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
        if a.bufnr == b.bufnr then return false end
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
    sort_buffers_by_last_used(bufs)
    for _, b in ipairs(bufs) do
        if vim.api.nvim_buf_is_valid(b.bufnr) and vim.bo[b.bufnr].buflisted then
            local raw_path = b.name ~= "" and vim.fn.fnamemodify(b.name, ":.") or ""
            local name = b.name ~= "" and vim.fn.fnamemodify(b.name, ":t") or "[No Name]"

            table.insert(state.items, {
                bufnr = b.bufnr,
                name = name,
                path = raw_path,
            })
            if #state.items >= 20 then break end
        end
    end
    if #state.items == 0 then
        vim.notify("No listed buffers", vim.log.levels.INFO)
        return false
    end
    state.current_idx = (#state.items > 1) and 2 or 1
    return true
end

local function prune_invalid_items()
    for i = #state.items, 1, -1 do
        if not vim.api.nvim_buf_is_valid(state.items[i].bufnr) then
            table.remove(state.items, i)
        end
    end
end

local function start_key_monitor(reverse)
    if state.is_active then
        switch_select_buffer(not reverse)
        return
    end

    if state.is_dirty then
        state.is_dirty = false
        refresh_buffers()
    else
        prune_invalid_items()
    end

    if #state.items == 0 then return end

    state.is_active = true
    if #state.items > 1 then
        state.current_idx = reverse and #state.items or 2
    else
        state.current_idx = 1
    end

    open_window()
    render_list()
    M_input.start(M_input.VK.CTRL)

    stop_timer()
    state.timer = vim.uv.new_timer()
    state.timer:start(10, 10, vim.schedule_wrap(function()
        if not state.is_active then
            stop_timer()
            return
        end

        if not M_input.is_key_pressed(M_input.VK.CTRL) then
            confirm_and_jump()
            return
        end

        while true do
            local ok, char = pcall(vim.fn.getcharstr, 0)
            if not ok or char == "" or char == "\0" then
                break
            end

            if char == CTRL_SHIFT_TAB or char == SHIFT_TAB or (char == TAB and M_input.is_key_pressed(M_input.VK.SHIFT)) then
                switch_select_buffer(false)
            elseif char == CTRL_TAB or char == TAB then
                switch_select_buffer(true)
            elseif char == CTRL_d then
                delete_current_item()
            elseif char == ENTER then
                confirm_and_jump()
                return
            elseif char == ESC or char:match("^\x1b%[27") or char == "q" then
                hide_window()
                return
            end
        end
    end))
end

local function buffer_setup()
    if not state.buf or not vim.api.nvim_buf_is_valid(state.buf) then
        state.buf = vim.api.nvim_create_buf(false, true)
        vim.bo[state.buf].buftype = "nofile"
        vim.bo[state.buf].bufhidden = "hide"
        vim.bo[state.buf].swapfile = false
    end
end

function M.setup()
    if state.initialized then return end

    local group = vim.api.nvim_create_augroup("BufferManager", { clear = true })
    vim.api.nvim_create_autocmd({ "BufAdd", "BufEnter", "BufDelete", "BufWipeout" }, {
        group = group,
        callback = function()
            state.is_dirty = true
        end,
    })

    vim.api.nvim_create_autocmd("VimLeavePre", {
        group = group,
        callback = function()
            if state.is_active then
                hide_window()
            end
            if M_input.daemon_job then
                pcall(vim.fn.jobstop, M_input.daemon_job)
                M_input.daemon_job = nil
            end
            if M_input.x11 and M_input.x11_dpy then
                pcall(M_input.x11.XCloseDisplay, M_input.x11_dpy)
                M_input.x11_dpy = nil
            end
        end,
    })

    buffer_setup()
    M_input.start_daemon()
    state.initialized = true
    state.is_dirty = true

    if is_linux and not M_input.x11_dpy then
        vim.keymap.set("n", "<Tab>", function()
            if M_input.ctrl_held then
                vim.schedule(function()
                    M.switch(M_input.shift_held)
                end)
                return ""
            end
            return "<Tab>"
        end, { expr = true, silent = true, desc = "Wayland Ctrl-Tab Fallback" })
    end
end

function M.switch(reverse)
    if not state.initialized then
        M.setup()
    end
    start_key_monitor(reverse)
end

function M.is_ctrl_held()
    if not state.initialized then
        M.setup()
    end
    return M_input.is_key_pressed(M_input.VK.CTRL)
end

function M.is_shift_held()
    if not state.initialized then
        M.setup()
    end
    return M_input.is_key_pressed(M_input.VK.SHIFT)
end

M.setup()

return M
