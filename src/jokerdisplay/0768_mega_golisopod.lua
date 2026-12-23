local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

return {
    dict = {
        ["@j_lovely_mega_golisopod"] = {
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
                local x = e.x_mult or 4
                local ready = (not card.debuff) or e.extra_first
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = not ready
            end,
        },
    },
}
