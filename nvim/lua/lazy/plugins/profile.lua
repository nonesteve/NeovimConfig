
return {
    "stevearc/profile.nvim",
    -- 只有设置了 NVIM_PROFILE 环境变量时才加载它，平时完全零开销
    cond = os.getenv("NVIM_PROFILE") ~= nil,
    config = function()
        local should_profile = os.getenv("NVIM_PROFILE")
        if should_profile then
            require("profile").instrument_autocmds()
            if should_profile:lower():match("^start") then
                require("profile").start("*")
            else
                require("profile").instrument("*")
            end
        end

        local function toggle_profile()
            local prof = require("profile")
            if prof.is_recording() then
                prof.stop()
                vim.ui.input({ prompt = "Save profile to:", completion = "file", default = "profile.json" }, function(filename)
                    if filename then
                        prof.export(filename)
                        vim.notify(string.format("Wrote %s", filename))
                    end
                end)
            else
                prof.start("*")
            end
        end

        vim.keymap.set("", "<f1>", toggle_profile, { desc = "Toggle Neovim Profile" })
    end,
}
