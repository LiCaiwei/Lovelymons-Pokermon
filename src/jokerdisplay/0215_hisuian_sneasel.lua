return {
    dict = {
        ["@j_lovely_hisuian_sneasel"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.mult or 0
                card.joker_display_values.mult = v
                card.joker_display_values.disabled = false
            end,
        },
        ["@j_lovely_sneasler"] = {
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
                card.joker_display_values.mult = m
                card.joker_display_values.xmult = math.floor(x * 100 + 0.5) / 100
                card.joker_display_values.disabled = false
            end,
        },
    },
}
