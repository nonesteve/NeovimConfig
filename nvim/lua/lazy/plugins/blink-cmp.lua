return {
    'saghen/blink.cmp',
    version = "v1.10.2",
    dependencies = {
        'rafamadriz/friendly-snippets',
        commit = "6cd7280adead7f586db6fccbd15d2cac7e2188b9",
    },
    event = "VeryLazy",

    opts = {
        appearance = {
            nerd_font_variant = 'mono'
        },

        sources = {
            default = { 'lsp', 'path', 'snippets', 'buffer' },
        },

        completion = {
            menu = { auto_show = false },
            documentation = { auto_show = true, auto_show_delay_ms = 500 },
            -- ghost_text = { enabled = true },
        },
        keymap = {
            preset = 'super-tab',
        },
    },
}
