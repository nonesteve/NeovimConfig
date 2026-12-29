local jobs = math.max(1, math.floor(vim.uv.available_parallelism() * 0.75))
local is_win = vim.fn.has("win32") == 1
local is_mac = vim.fn.has("mac") == 1

local function get_clangd_query_driver()
    if is_win then
        -- Windows 下优先匹配本地工具链，可按需添加 arm-none-eabi-gcc*.exe 等
        return "--query-driver=D:/Code/Tools/llvm/bin/clang*.exe"
    elseif is_mac then
        return "--query-driver=/usr/bin/clang*,/opt/homebrew/bin/*gcc*,/opt/homebrew/bin/*clang*"
    else
        -- Linux 常见系统编译器与交叉编译器路径
        return "--query-driver=/usr/bin/clang*,/usr/bin/gcc*,/usr/bin/g++*,/usr/bin/arm-none-eabi-*"
    end
end

return {
    {
        "mason-org/mason.nvim",
        version = "v2.2.1",
        cmd = "Mason",
        opts = {
            ui = {
                icons = {
                    package_installed = "✓",
                    package_pending = "➜",
                    package_uninstalled = "✗",
                },
            },
        },
    },
    {
        "neovim/nvim-lspconfig",
        version = "v2.8.0",
        event = { "BufReadPre", "BufNewFile" },
        dependencies = {
            "mason-org/mason.nvim",
            { "mason-org/mason-lspconfig.nvim", version = "v2.1.0" },
            "saghen/blink.cmp",
        },
        opts = {
            servers = {
                lua_ls = {},
                clangd = {
                    cmd = {
                        "clangd",
                        "--background-index",
                        "--pch-storage=memory",
                        "-j=" .. jobs,
                        "--limit-results=50",
                        "--header-insertion=never",
                        "--completion-style=detailed",
                        "--function-arg-placeholders=0",
                        get_clangd_query_driver(),
                    },
                },
                neocmake = {},
                marksman = {},
            },
        },
        config = function(_, opts)
            -- 此时 dependencies 已确保 mason.nvim 初始化完毕，mason/bin 已在 PATH 中
            local server_to_bin = {
                lua_ls = "lua-language-server",
                neocmake = "neocmakelsp",
            }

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

            local capabilities = require("blink.cmp").get_lsp_capabilities()
            for server, server_opts in pairs(opts.servers) do
                server_opts.capabilities = capabilities
                vim.lsp.config(server, server_opts)
                vim.lsp.enable(server)
            end
        end,
    },
}
