return {
    "saghen/blink.cmp",
    -- Release tags let blink download its prebuilt Rust fuzzy matcher.
    version = "1.*",
    -- Load eagerly so its plugin/ file registers LSP capabilities via
    -- vim.lsp.config("*") before any server starts.
    lazy = false,
    opts = {
        keymap = {
            preset = "enter",
            ["<C-y>"] = { "select_and_accept" },
        },
        completion = {
            documentation = { auto_show = true, auto_show_delay_ms = 300 },
        },
        signature = { enabled = true },
        sources = {
            default = { "lsp", "path", "snippets", "buffer" },
        },
    },
}
