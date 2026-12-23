local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_popplio"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.mult or 4
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_brionne"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.mult or 4
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_primarina"] = {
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
                local x = e.x_mult or 1
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = x <= 1
            end,
        },
    },
}
