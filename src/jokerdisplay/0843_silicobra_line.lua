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
            v.chips = "+" .. e.chips
            if kind ~= "baby" then
                v.mult = " +" .. e.mult .. " "
                v.factor = "X" .. (e.held or 1.8)
            end
        end,
    }
end

return {dict = {
    ["@j_lovely_silicobra"] = display("baby"),
    ["@j_lovely_sandaconda"] = display("snake"),
    ["@j_lovely_gmax_sandaconda"] = display("giant"),
}}
