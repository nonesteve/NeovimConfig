return {
    {
        "smjonas/inc-rename.nvim",
        commit = "0074b551a17338ccdcd299bd86687cc651bcb33d",
        cmd = "IncRename",
        opts = {}
    },
    {
        "j-hui/fidget.nvim",
        version = "v1.6.1",
        event = "LspAttach",
        opts = {},
    },
    {
        "echasnovski/mini.icons",
        version = "v0.17.0",
        opts = {},
        lazy = true,

    },
    {
        "echasnovski/mini.statusline",
        version = "v0.17.0",
        opts = {
            set_vim_settings = false,
            content = {
                active = function()
                     local is_float = vim.api.nvim_win_get_config(0).relative ~= ""
      
                    -- 2. 检查特定类型 (Oil, 终端等)
                    local is_excluded = vim.bo.filetype == 'ministarter' or vim.bo.buftype == 'terminal'
                    if is_float or is_excluded  then
                        return ''
                    end
                    local statusline = require("mini.statusline")
                    local mode, mode_hl = statusline.section_mode({ trunc_width = 120 })
                    local git           = statusline.section_git({ trunc_width = 40 })
                    local diff          = statusline.section_diff({ trunc_width = 40 })
                    local diagnostics   = statusline.section_diagnostics({ trunc_width = 75 })
                    local lsp           = statusline.section_lsp({ trunc_width = 75 })
                    local filename      = statusline.section_filename({ trunc_width = 140 })
                    local fileinfo      = statusline.section_fileinfo({ trunc_width = 120 })
                    local location      = statusline.section_location({ trunc_width = 75 })
                    local search        = statusline.section_searchcount({ trunc_width = 75 })

                    return statusline.combine_groups({
                        { hl = mode_hl,                  strings = { "", mode, "" } },
                        "%#Normal# ",
                        { hl = "MiniStatuslineDevinfo",  strings = { git, diff } },
                        "%#Normal# ", 
                        "%<", 
                        { hl = "MiniStatuslineFilename", strings = { " " .. filename .. " " } },
                        "%=",
                        { hl = "MiniStatuslineDevinfo",  strings = { diagnostics, lsp } },
                        "%#Normal# ",

                        { hl = "MiniStatuslineFileinfo", strings = { fileinfo } },
                        "%#Normal# ",
                        { hl = mode_hl,                  strings = { "", search .. location, "" } },
                    })
                end,
            },
        },
    },
    {
        "echasnovski/mini.comment",
        version = "v0.17.0",
        event = "VeryLazy",
        opts = {
            options = {},
        },
    },

}
