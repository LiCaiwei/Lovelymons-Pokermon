return {
    dict = {
        ["@j_lovely_galarian_farfetchd"] = {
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
                local x = e.Xmult or 1
                card.joker_display_values.xmult = string.format("%.2f", x + 1e-9)
                card.joker_display_values.disabled = x <= 1
            end,
        },
        ["@j_lovely_sirfetchd"] = {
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
                local X = e.Xmult or 1
                local hands = (G.GAME and G.GAME.current_round and G.GAME.current_round.hands_played) or 0
                local v = ((hands + 1) % 2 == 1) and (X * 3) or 1
                card.joker_display_values.xmult = string.format("%.2f", v + 1e-9)
                card.joker_display_values.disabled = v <= 1
            end,
        },
    },
}
