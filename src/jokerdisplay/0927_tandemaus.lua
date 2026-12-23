local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_tandemaus"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.mult or 0
                card.joker_display_values.mult = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_maushold"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.mult or 0
                card.joker_display_values.mult = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
    },
}
