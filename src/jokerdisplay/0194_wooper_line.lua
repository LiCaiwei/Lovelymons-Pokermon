local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function hazard_total()
    local n = 0
    for _, c in ipairs(G.playing_cards or {}) do
        if c and not c.destroyed and SMODS.has_enhancement(c, "m_poke_hazard") then
            n = n + 1
        end
    end
    return n
end

return {
    dict = {
        ["@j_lovely_paldean_wooper"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = (e.mult_per or 0) * hazard_total()
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_clodsire"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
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
                local v = (e.mult_per or 0) * hazard_total()
                local x = 1 + (e.x_round or 0)
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = v <= 0 and x <= 1
            end,
        },
    },
}