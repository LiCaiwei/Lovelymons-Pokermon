return {
    dict = {
        ["@j_lovely_galarian_zapdos"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local round = G.GAME and G.GAME.current_round
                -- Preview the value after the currently selected play is made.
                local hands_left = math.max(0, (round and (round.hands_left or 0) or 0) - 1)
                local dollars = ((G.GAME and G.GAME.dollars) or 0) + ((G.GAME and G.GAME.dollar_buffer) or 0)
                local money_steps = math.floor(dollars / (e.money_mod or 5))
                local v = hands_left * money_steps * (e.chip_mod or 10)
                card.joker_display_values.chips = v
                card.joker_display_values.disabled = v <= 0
            end,
        },
    },
}
