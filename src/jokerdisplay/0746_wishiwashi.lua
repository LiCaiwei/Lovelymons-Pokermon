local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    v = v:gsub("0+$", ""):gsub("%.$", "")
    return v
end

return {
    dict = {
        ["@j_lovely_wishiwashi"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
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
                local chips, xmult = 0, 1
                if (e.form or 0) == 1 then
                    xmult = 1 + (e.gain or 0.3) * (1 + #(e.parts or {}))
                else
                    chips = e.chips or 8
                end
                card.joker_display_values.chips = fmt(chips)
                card.joker_display_values.xmult = fmt(xmult)
                card.joker_display_values.disabled = chips <= 0 and xmult <= 1
            end,
        },
    },
}
