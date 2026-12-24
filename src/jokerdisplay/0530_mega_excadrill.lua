local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_mega_excadrill"] = {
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
                local deficit = math.max(0, (G.GAME and G.GAME.starting_deck_size or 0) - #(G.playing_cards or {}))
                local x = math.max(1, 1 + deficit * (e.per or 0.2))
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = x <= 1
            end,
        },
    },
}
