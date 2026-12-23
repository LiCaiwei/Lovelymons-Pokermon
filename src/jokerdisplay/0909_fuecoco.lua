local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function value(card)
    local e = card.ability and card.ability.extra
    return ((e and e.base_chips) or 0) + ((e and e.bonus_chips) or 0)
end

return {
    dict = {
        ["@j_lovely_fuecoco"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra
                local v = (e and e.mult) or 0
                card.joker_display_values.mult = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_crocalor"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra
                local v = (e and e.mult) or 0
                card.joker_display_values.mult = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_skeledirge"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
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
                local m = e.mult or 0
                local x = e.Xmult or 1
                card.joker_display_values.mult = fmt(m)
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = m <= 0 and x <= 1
            end,
        },
    },
}
