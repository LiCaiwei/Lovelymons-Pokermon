return {
    dict = {
        ["@j_lovely_primal_kyogre"] = {
            text = {
                { text = "筹码²", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                card.joker_display_values.disabled = false
            end,
        },
    },
}
