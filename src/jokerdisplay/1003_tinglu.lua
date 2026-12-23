return {
    dict = {
        ["@j_lovely_tinglu"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = e.chips or 0
                card.joker_display_values.chips = v
                card.joker_display_values.disabled = v <= 0
            end,
        },
    },
}
