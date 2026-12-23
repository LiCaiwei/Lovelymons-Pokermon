local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_cramorant"] = {
            text = {
                { ref_table = "card.joker_display_values", ref_value = "chips_text", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
                {
                    border_nodes = {
                        { text = "X" },
                        { ref_table = "card.joker_display_values", ref_value = "xmult", retrigger_type = "exp" },
                    },
                    border_colour = G.C.MULT,
                },
                { ref_table = "card.joker_display_values", ref_value = "money_text", colour = G.C.MONEY },
            },
            text_config = { colour = G.C.WHITE },
            calc_function = function(card)
                local e = card.ability.extra
                local kind = e.kind or 0
                local chips = 0
                local mult, xmult, money = 0, 1, 0
                if kind == 1 then chips = e.basic or 80
                elseif kind == 2 then chips, mult = e.fish or 150, e.fish_mult or 15
                elseif kind == 4 then xmult, money = e.pika_xmult or 3, e.cash or 3 end
                card.joker_display_values.chips_text = (chips > 0) and ("+" .. fmt(chips)) or ""
                card.joker_display_values.mult_text = (mult > 0) and ("+" .. fmt(mult)) or ""
                card.joker_display_values.xmult = fmt(xmult)
                card.joker_display_values.money_text = (money > 0) and ("$" .. money) or ""
                card.joker_display_values.disabled = chips <= 0 and mult <= 0 and xmult <= 1 and money <= 0
            end,
        },
    },
}
