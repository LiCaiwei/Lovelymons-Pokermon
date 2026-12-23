return {
    dict = {
        ["@j_lovely_mienshao"] = {
            text = {
                {
                    border_nodes = {
                        { text = "X" },
                        { ref_table = "card.joker_display_values", ref_value = "x", retrigger_type = "exp" },
                    },
                    border_colour = G.C.MULT,
                },
            },
            text_config = { colour = G.C.WHITE },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                card.joker_display_values.x = e.x_mult or 3
                card.joker_display_values.disabled = not e.x_pending
            end,
        },
    },
}
