return {
    {
        "neovim/nvim-lspconfig",
        version = "v2.8.0",
        event = "VeryLazy",
        opts = {
            servers = {
                lua_ls = {},
                clangd = {},
                neocmake = {},
                marksman = {},
            },
        },
        config = function(_, opts)
            require("mason-lspconfig").setup({
                ensure_installed = vim.tbl_keys(opts.servers),
            })

            local capabilities = require('blink.cmp').get_lsp_capabilities()

            for server, server_opts in pairs(opts.servers) do
                server_opts.capabilities = capabilities
                
                vim.lsp.config(server, server_opts)
                vim.lsp.enable(server)
            end
        end
    },
    {
        "mason-org/mason.nvim",
        version = "v2.2.1",
        event = "VeryLazy",
        opts = {
            ui = {
                icons = {
                    package_installed = "✓",
                    package_pending = "➜",
                    package_uninstalled = "✗"
                }
            }
        }
    },
    {
        "mason-org/mason-lspconfig.nvim",
        version = "v2.1.0",
        event = "VeryLazy",
        opts = {},
    },

}
