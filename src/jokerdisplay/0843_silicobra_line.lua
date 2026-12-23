local function display(kind)
    local nodes = {{ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS}}
    if kind ~= "baby" then
        nodes[2] = {ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT}
        nodes[3] = {border_colour = G.C.MULT, border_nodes = {
            {ref_table = "card.joker_display_values", ref_value = "factor", colour = G.C.WHITE},
        }}
    end
    return {
        text = nodes,
        text_config = {colour = G.C.WHITE},
        calc_function = function(card)
            local e, v = card.ability.extra, card.joker_display_values
            local selected = (G.hand and G.hand.highlighted) or {}
            local chips, mult, factor = 0, 0, 0
            for _, c in ipairs(selected) do
                if not c.debuff then
                    if kind == "baby" and pokermon.is_desert(c) then
                        chips = chips + (e.chips or 0)
                    elseif kind == "snake" then
                        if c:is_suit("Diamonds") then chips = chips + (e.chips or 0) end
                        if SMODS.has_enhancement(c, "m_stone") then mult = mult + (e.mult or 0) end
                        if c.config.center.key == "m_steel" then factor = e.held or 1.8 end
                    elseif kind == "giant" and pokermon.is_desert(c) then
                        chips = chips + (e.chips or 0)
                        mult = mult + (e.mult or 0)
                    end
                end
            end
            v.chips = chips > 0 and ("+" .. chips) or ""
            if kind ~= "baby" then
                v.mult = mult > 0 and (" +" .. mult .. " ") or ""
                v.factor = factor > 0 and ("X" .. factor) or ""
            end
        end,
    }
end

return {dict = {
    ["@j_lovely_silicobra"] = display("baby"),
    ["@j_lovely_sandaconda"] = display("snake"),
    ["@j_lovely_gmax_sandaconda"] = display("giant"),
}}
