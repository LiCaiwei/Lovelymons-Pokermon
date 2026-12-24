local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_necrozma"] = {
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
                local form = e.form or 0
                local x = (form == 1 or form == 2) and (e.xgain or 1) or 1
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = (form ~= 1 and form ~= 2) or x <= 1
            end,
        },
    },
}
