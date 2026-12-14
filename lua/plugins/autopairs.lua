-- nvim-autopairs: typing ( [ { " ' ` inserts the closing character too.
-- Typing the closer just steps over it, <BS> between a pair deletes both, and <CR> between
-- brackets splits them onto separate lines. Rust lifetimes ('a, &'static) don't get a closing quote.
return {
    {
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        opts = {
            check_ts = true, -- use treesitter to skip pairing inside strings/comments where it'd be wrong
            fast_wrap = {}, -- <M-e> after an opener wraps the next word/expression in the pair
        },
    },
}
