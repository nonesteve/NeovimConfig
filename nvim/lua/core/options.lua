local opt = vim.opt
vim.g.mapleader = " "

if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
    vim.opt.shell = "cmd.exe"
    vim.opt.shell = "/bin/bash"
end

vim.o.background = "dark"
vim.opt.clipboard = "unnamedplus"

-- neovide configuration --
if vim.g.neovide then
    -- 全屏设置
    local function toggle_fullscreen()
        vim.g.neovide_fullscreen = not vim.g.neovide_fullscreen
    end
    vim.keymap.set({ "n", "v", "i", "t" }, "<M-CR>", toggle_fullscreen, { desc = "Toggle Fullscreen" })
    
    vim.g.neovide_cursor_vfx_mode = "pixiedust"
    vim.g.neovide_cursor_vfx_particle_density = 7.0
    -- 动画平滑度（0.15 - 0.2 比较跟手，不拖泥带水）
    vim.g.neovide_cursor_animation_length = 0.05
    -- 导轨偏移（模拟物理惯性）
    vim.g.neovide_cursor_trail_size = 0.2
    vim.g.neovide_scroll_animation_length = 0.2   -- 让长距离跳转更平缓
    vim.o.guifont = "CaskaydiaMono Nerd Font Mono:h12"

    -- 窗口透明度（配合毛玻璃效果，看代码更有层次感）
    vim.g.neovide_opacity = 0.9
    -- 模糊效果 (仅限 Windows/macOS)
    vim.g.neovide_window_blurred = true


    -- 记住窗口位置，下次打开时自动恢复
    vim.g.neovide_remember_window_size = true
    -- 帧率限制 (如果你是电竞屏，可以设为 144)
    vim.g.neovide_refresh_rate = 144

    -- 解决 Alt 键在某些系统下被窗口管理器拦截的问题
    -- vim.g.neovide_input_use_logo = true
    vim.keymap.set({'c', 'i', 't'}, '<S-Insert>', function()
        local content = vim.fn.getreg('+')
        if content and content ~= "" then
            -- 直接将内容送入输入队列，'n' 表示不进行二次映射处理
            -- 这种方式比 vim.paste 更直接，且不会触发 editor.lua 的 nil 报错
            vim.api.nvim_feedkeys(content, 'n', false)
        end
    end, { noremap = true, silent = true })

    vim.keymap.set("n", "<leader>nw", function()
        if vim.fn.has("mac") == 1 then
            vim.fn.jobstart({ "open", "-n", "-a", "Neovide" }, { detach = true })
        elseif vim.fn.has("win32") == 1 then
            vim.fn.jobstart({ "cmd.exe", "/c", "start", "neovide" }, { detach = true })
        else
            vim.fn.jobstart({ "neovide" }, { detach = true })
        end
    end, { desc = "Open new Neovide window" })

end

-- 全局状态栏
vim.opt.laststatus = 3
-- 禁用swap
opt.swapfile = false

-- 光标闪烁
opt.guicursor = "n-v-c:block-blinkwait700-blinkoff400-blinkon250,i-ci-ve:ver25-blinkwait700-blinkoff400-blinkon250"
-- opt.guicursor = "n-v-c:block-blinkwait700-blinkoff400-blinkon250,i-ci-ve:ver25-blinkwait175-blinkoff150-blinkon175"

-- --- 基础显示 ---
opt.number = true
-- opt.relativenumber = true -- 建议开启，配合 flash.nvim 跳行极快
opt.cursorline = true
opt.termguicolors = true
opt.signcolumn = "yes"
opt.wrap = false
opt.mouse = "a"

-- --- 缩进设置 ---
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.autoindent = true

-- --- 搜索设置 ---
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = false

-- --- 窗口分割 ---
opt.splitright = true
opt.splitbelow = true

-- 最近文件列表过滤
local session_group = vim.api.nvim_create_augroup("SessionAndOldFiles", { clear = true })
vim.api.nvim_create_autocmd("VimLeavePre", {
    group = session_group,
    callback = function()
        -- 2. 处理最近文件列表过滤
        vim.v.oldfiles = vim.tbl_filter(function(file)
            -- 过滤掉不可读文件、Git 提交消息和临时文件
            local exists = vim.fn.filereadable(file) == 1
            local is_not_temp = not file:match("COMMIT_EDITMSG$") 
                           and not file:match("/tmp/") 
                           and not file:match("TUTORIAL$") -- 过滤教程文件
            return exists and is_not_temp
        end, vim.v.oldfiles)
        -- 3. 显式写入 shada 确保过滤结果立即落地
        vim.cmd("wshada!")
    end,
})

vim.opt.formatoptions:append({ "r", "o" })


local uname = vim.uv.os_uname()
local os = uname.sysname:lower()
local is_wsl = vim.env.WSL_DISTRO_NAME ~= nil or uname.release:lower():find("microsoft") ~= nil
if os == "windows_nt" then

elseif is_wsl then
    local function fast_no_paste(reg)
      return function(lines)
        -- Do nothing! We use terminal shortcut Ctrl+Shift+V to paste into Neovim instead
      end
    end

    vim.g.clipboard = {
      name = "OSC52-WSL",
      copy = {
        ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
        ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
      },
      paste = {
        ["+"] = fast_no_paste("+"),
        ["*"] = fast_no_paste("*"),
      },
    }
elseif os == "linux" then

end

-- 恢复命令
-- vim.api.nvim_create_user_command("Resume", function()
--     local file = session_path .. vim.fn.sha256(vim.fn.getcwd()) .. ".vim"
--     if vim.fn.filereadable(file) ~= 0 then
--         vim.cmd.source(file)
--     end
-- end, {})

-- --- 性能细节 ---
opt.updatetime = 200 -- 影响 gitsigns 渲染速度和 LSP 响应
opt.timeoutlen = 300 -- 影响 which-key 弹出速度
