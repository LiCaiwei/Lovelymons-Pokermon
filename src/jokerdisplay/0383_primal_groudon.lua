return {
    dict = {
        ["@j_lovely_primal_groudon"] = {
            text = {
                { text = "倍率³", colour = G.C.MULT },
            },
            calc_function = function(card)
                card.joker_display_values.disabled = false
            end,
        },
    },
}
