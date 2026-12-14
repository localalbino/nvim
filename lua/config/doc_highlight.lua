-- Highlighting for example code inside doc comments.
-- The queries live in after/queries/{rust,markdown}/injections.scm; this file registers the
-- directive they use. It must be loaded before any buffer is parsed (see init.lua).

-- Info-string words rustdoc treats as attributes of a Rust code block.
local rustdoc_attrs = {
    rust = true, ignore = true, no_run = true, should_panic = true, compile_fail = true,
    test_harness = true, standalone_crate = true,
    edition2015 = true, edition2018 = true, edition2021 = true, edition2024 = true,
}

local function is_rust_fence(info)
    if info == "" then
        return true -- rustdoc's default language
    end
    if info == "rust" then
        return false -- the stock markdown query already injects it; don't inject twice
    end
    for word in info:gmatch("[^,%s]+") do
        if not rustdoc_attrs[word] and not word:match("^E%d+$") then -- E0308-style error codes
            return false
        end
    end
    return true
end

vim.treesitter.query.add_directive("rustdoc-fence!", function(match, _, source, pred, metadata)
    if type(source) ~= "number" or vim.bo[source].filetype ~= "rust" then
        return
    end
    local nodes = match[pred[2]]
    local fence = type(nodes) == "table" and nodes[#nodes] or nodes
    if not fence then
        return
    end

    local info = ""
    for child in fence:iter_children() do
        if child:type() == "info_string" then
            info = vim.trim(vim.treesitter.get_node_text(child, source))
            break
        end
    end

    if is_rust_fence(info) then
        metadata["injection.language"] = "rust"
    end
end, { force = true })
