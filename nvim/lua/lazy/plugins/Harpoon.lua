return {
    "ThePrimeagen/harpoon",
    commit = "87b1a3506211538f460786c23f98ec63ad9af4e5",
    event = "VeryLazy",
    branch = "harpoon2",
    dependencies = { 
        "nvim-lua/plenary.nvim",
        version = "v0.1.4",
    },
    config = function()
        local harpoon = require("harpoon")
        harpoon:setup({
            settings = {
                save_on_toggle = true,
                sync_on_ui_close = true,
            },
        })
        
        -- <leader>a: 将当前文件标记（固定）到 Harpoon
        vim.keymap.set("n", "<C-a>", function()
        local harpoon = require("harpoon")
        local item = {
            value = vim.api.nvim_buf_get_name(0),
            context = {
                row = vim.api.nvim_win_get_cursor(0)[1],
                col = vim.api.nvim_win_get_cursor(0)[2],
            }
        }
        
        -- 查找是否已在列表中
        local list = harpoon:list()
        local found_idx = nil
        for i, mark in ipairs(list.items) do
            if mark.value == item.value then
                found_idx = i
                break
            end
        end

        if found_idx then
            list:removeAt(found_idx)
            vim.notify("󱡁 Removed from Harpoon")
        else
            list:add()
            vim.notify("󱡅 Added to Harpoon")
        end
    end)
        -- <C-e>: 唤出 Harpoon 列表界面 (类似 VS Code 的切换器)
        vim.keymap.set("n", "<C-e>", function() 
            harpoon.ui:toggle_quick_menu(harpoon:list()) 
        end, { desc = "Harpoon Menu" })
        -- <C-c>: 清空整个 Harpoon 列表 (谨慎使用)
        vim.keymap.set("n", "<C-c>", function()
            local harpoon = require("harpoon")
            harpoon:list():clear()
        end, { desc = "Harpoon Clear All" })

        -- 极速直达 (嵌入式调试最常用)
        -- 按 Ctrl + 数字直接跳到对应的核心文件
        vim.keymap.set("n", "<C-1>", function() harpoon:list():select(1) end)
        vim.keymap.set("n", "<C-2>", function() harpoon:list():select(2) end)
        vim.keymap.set("n", "<C-3>", function() harpoon:list():select(3) end)
        vim.keymap.set("n", "<C-4>", function() harpoon:list():select(4) end)
    end,
}