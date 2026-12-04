local jobs = math.max(1, math.floor(vim.uv.available_parallelism() * 0.75))

return {
    {
        "neovim/nvim-lspconfig",
        version = "v2.8.0",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            servers = {
                lua_ls = {},
                clangd = {
                    mason = false,
                    cmd = {
                        "clangd",
                        "--background-index",
                        "--pch-storage=memory",
                        "-j=" .. jobs,
                        "--limit-results=50",
                        "--header-insertion=never",
                        "--completion-style=detailed",
                        "--function-arg-placeholders=0",
                        "--query-driver=D:/Code/Tools/llvm/bin/clang*.exe",
                    },
                    -- on_attach = function(client, _)
                    --     client.server_capabilities.semanticTokensProvider = nil
                    -- end,
                },
                neocmake = {},
                marksman = {},
            },
        },
        config = function(_, opts)
            -- avoid the lsp server name is different from bin.
            local server_to_bin = {
                lua_ls = "lua-language-server",
            }
            -- check lsp exist, avoid duplicate download
            local ensure_servers = {}
            for server, server_opts in pairs(opts.servers) do
                if server_opts.bin_path and vim.fn.executable(server_opts.bin_path) == 1 then
                    server_opts.cmd = server_opts.cmd or {}
                    server_opts.cmd[1] = server_opts.bin_path
                end

                local use_mason = server_opts.mason
                if use_mason == nil then
                    local bin_name = (server_opts.cmd and server_opts.cmd[1])
                        or server_to_bin[server]
                        or server
                    use_mason = (vim.fn.executable(bin_name) == 0)
                end

                if use_mason then
                    table.insert(ensure_servers, server)
                end
                server_opts.mason = nil
            end

            require("mason-lspconfig").setup({
                ensure_installed = ensure_servers,
                automatic_enable = false,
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
