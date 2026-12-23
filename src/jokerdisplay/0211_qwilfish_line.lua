local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_hisuian_qwilfish"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.chips or 0
                card.joker_display_values.chips = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_overqwil"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.chips or 0
                card.joker_display_values.chips = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
    },
}
