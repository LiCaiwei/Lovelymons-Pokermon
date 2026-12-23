local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["hisuian_typhlosion"] = {
            text = {
                { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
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
                local e = (card.ability and card.ability.extra) or {}
                local left = (G.GAME and G.GAME.current_round and G.GAME.current_round.discards_left) or 0
                local m = (e.mult or 16) * left
                local x = e.pending_x and (1 + (e.Xmult or 0.5)) or 1
                card.joker_display_values.mult_text = m > 0 and ("+" .. fmt(m)) or ""
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = m <= 0 and x <= 1
            end,
        },
    },
}
