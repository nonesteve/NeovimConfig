return {
    {
        "echasnovski/mini.starter",
        version = "v0.17.0",
        -- event = "VimEnter",
        config = function()
            local starter = require("mini.starter")

            starter.setup({
                silent = true,
                header = [[
                               __
  ___     ___    ___   __  __ /\_ \    ___ ___
 / _ `\  / __`\ / __`\ /\ \/\ \/\ \  / __` __`\
/\ \/\ \/\  __///\ \_\ \ \ \_/ |\ \ \/\ \/\ \/\ \
\ \_\ \_\ \____\ \____/\ \___/  \ \_\ \_\ \_\ \_\
 \/_/\/_/\/____/\/___/  \/__/    \/_/\/_/\/_/\/_/
                ]],

                items = {
                    {
                        name = "  Find File",
                        action = function() require('fzf-lua').files() end,
                        section = "Search",
                        shortcut = "f",
                    },
                    {
                        name = "  Recent Files",
                        action = function() require('fzf-lua').oldfiles() end,
                        section = "Search",
                        shortcut = "r"
                    },
                    {
                        name = "  Live Grep",
                        action = function() require('fzf-lua').live_grep() end,
                        section = "Search",
                        shortcut = "g"
                    },
                    {
                        name = "  Configuration",
                        action = function()
                            local config_path = vim.fn.stdpath('config')
                            require('fzf-lua').files({
                                cwd = config_path,
                                actions = {
                                    ["default"] = function(selected, opts)
                                        require('fzf-lua').actions.file_edit(selected, opts)
                                        pcall(vim.api.nvim_set_current_dir, vim.fs.dirname(config_path))
                                    end,
                                },
                            })
                        end,
                        section = "Search",
                        shortcut = "c"
                    },
                    {
                        name = "  List Porject",
                        action =  function() require("util.common").open_project_picker() end,
                        section = "Session",
                        shortcut = "s"
                    },
                    {
                        name = "  Last Session",
                        action = function() require("persistence").load({ last = true }) end,
                        section = "Session",
                        shortcut = "l"
                    },
                    {
                        name = "  File Explorer", 
                        action = function() require("oil").open_float() end,
                        section = "Builtin",
                        shortcut = "-"
                    },
                    {
                        name = "  Quit",
                        action = "qall",
                        section = "Builtin",
                        shortcut = "q"
                    },
                },
                evaluate_single = true,
                content_hooks = {
                    function(content)
                        for _, line in ipairs(content) do
                            for _, unit in ipairs(line) do
                                if unit.item and unit.item.shortcut then
                                    unit.string = string.format("%s  %s", unit.item.shortcut, unit.string)
                                end
                            end
                        end
                        return content
                    end,
                    starter.gen_hook.adding_bullet("➜  ", true),
                    starter.gen_hook.aligning("center", "center"),
                },

                footer = function()
                    local stats = require("lazy").stats()
                    return table.concat({
                        "  " .. stats.loaded .. "/" .. stats.count .. " plugins",
                        "⚡ " .. string.format("%.2f", stats.startuptime) .. "ms",
                        "🕒 " .. os.date("%H:%M"),
                    }, "  •  ")
                end,
            })
            local starter_group = vim.api.nvim_create_augroup("starter_group", { clear = true })

            vim.api.nvim_create_autocmd("User", {
                pattern = "MiniStarterOpened",
                group = starter_group,
                callback = function()
                    local old_mouse = vim.opt.mouse:get()
                    vim.opt.mouse = ""

                    vim.api.nvim_create_autocmd("BufLeave", {
                        buffer = vim.api.nvim_get_current_buf(),
                        once = true,
                        callback = function()
                            vim.opt.mouse = old_mouse
                        end,
                    })
                end,
            })
            vim.api.nvim_create_autocmd("User", {
                group = starter_group,
                pattern = "LazyVimStarted",
                callback = function()
                    if vim.fn.argc() == 0 then
                        vim.schedule(function()
                            starter.open()
                        end)
                    end
                end,
            })
        end,
    },
}
