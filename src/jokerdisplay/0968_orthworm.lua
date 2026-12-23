local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    v = v:gsub("0+$", ""):gsub("%.$", "")
    return v
end

return {
    dict = {
        ["@j_lovely_substitute"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local chips = e.chips or 50
                card.joker_display_values.chips = fmt(chips)
                card.joker_display_values.disabled = chips <= 0
            end,
        },
    },
}
