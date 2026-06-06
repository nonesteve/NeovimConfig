return {
    "folke/tokyonight.nvim",
    version = "v4.14.1",
    lazy = false,
    config = function()
        require("tokyonight").setup({
            style = "moon", 
            cache = true,
            transparent = false,
            styles = {
                sidebars = "dark",
                floats = "dark",
            },
        })
        vim.cmd([[colorscheme tokyonight]])
    end,
}