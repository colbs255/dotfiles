-- blink.cmp comes from nixpkgs (see xdg.dataFile in config/home-common.nix),
-- which ships the prebuilt Rust fuzzy matcher, so lazy.nvim doesn't need to
-- download a binary or build one with cargo.
return {
    "saghen/blink.cmp",
    dir = vim.fn.stdpath("data") .. "/blink.cmp",
    -- Load eagerly so its plugin/ file registers LSP capabilities via
    -- vim.lsp.config("*") before any server starts.
    lazy = false,
    opts = {
        keymap = { preset = "default" },
        completion = {
            documentation = { auto_show = true, auto_show_delay_ms = 300 },
        },
        signature = { enabled = true },
        sources = {
            default = { "lsp", "path", "snippets", "buffer" },
        },
        fuzzy = { implementation = "rust" },
    },
}
