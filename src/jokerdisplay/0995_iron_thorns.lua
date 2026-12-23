local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_iron_thorns"] = {
            text = {
                { ref_table = "card.joker_display_values", ref_value = "chips_text", colour = G.C.CHIPS },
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
                local c = e.chips or 0
                local x = e.Xmult or 1
                card.joker_display_values.chips_text = c > 0 and ("+" .. fmt(c)) or ""
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = c <= 0 and x <= 1
            end,
        },
    },
}
