return {
    dict = {
        ["@j_lovely_mienfoo"] = {
            text = {
                { ref_table = "card.joker_display_values", ref_value = "money_text", colour = G.C.MONEY },
            },
            text_config = { colour = G.C.MONEY },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local round = G.GAME and G.GAME.current_round
                local money = 0
                if not card.debuff and round and round.hands_played == 0
                    and G.STATE == G.STATES.SELECTING_HAND
                    and JokerDisplay.current_hand and next(JokerDisplay.current_hand)
                    and JokerDisplay.evaluate_hand() == "High Card" then
                    money = e.dollars or 0
                end
                local v = card.joker_display_values
                v.money_text = money > 0 and ("+$" .. number_format(money)) or ""
                v.disabled = money <= 0
            end,
        },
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
