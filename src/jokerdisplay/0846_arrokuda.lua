local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    v = v:gsub("0+$", ""):gsub("%.$", "")
    return v
end

return {
    dict = {
        ["@j_lovely_arrokuda"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.chips or 40
                card.joker_display_values.chips = v
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_barraskewda"] = {
            text = {
                {
                    border_nodes = {
                        { text = "X" },
                        { ref_table = "card.joker_display_values", ref_value = "xmult", retrigger_type = "exp" },
                    },
                    border_colour = G.C.MULT,
                },
            },
            text_config = { colour = G.C.WHITE },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local x = e.Xmult or 2
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = x <= 1
            end,
        },
    },
}
