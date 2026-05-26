return {
    {
        "nvim-treesitter/nvim-treesitter",
        build = ":TSUpdate",
        event = "VeryLazy",
        version = "v0.10.0",
        -- event = { "BufReadPost", "BufNewFile" },
        dependencies = {
            "nvim-treesitter/nvim-treesitter-context", -- 上下文吸顶
            "windwp/nvim-ts-autotag",                  -- 自动闭合标签
        },

        opts = {
            ensure_installed = { "c", "cpp", "lua", "cmake", "vim", "vimdoc", "query", "markdown", "markdown_inline" },
            auto_install = true,
            highlight = {
                enable = true,
                disable = function(lang, buf)
                    local max_filesize = 100 * 1024
                    local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
                    if ok and stats and stats.size > max_filesize then return true end
                end,
            },
            autotag = { enable = true },
            incremental_selection = {
                enable = true,
                keymaps = {
                    init_selection = "<CR>",
                    node_incremental = "<CR>",
                    node_decremental = "<BS>",
                },
            },
            indent = { enable = true },
        },
        config = function(_, opts)
            require("nvim-treesitter.install").compilers = { "zig", "clang", "gcc" }
            require("nvim-treesitter.install").prefer_git = false

            require("nvim-treesitter.configs").setup(opts)
            require("treesitter-context").setup({
                enable = true,
                max_lines = 3,
            })
        end,
   },
}