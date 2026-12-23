local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function held_king_count()
    if not (G.hand and G.hand.cards) then return 0 end
    local playing_hand = G.play and next(G.play.cards)
    local count = 0
    for _, playing_card in ipairs(G.hand.cards) do
        if playing_hand or not playing_card.highlighted then
            if playing_card.facing and not (playing_card.facing == "back") and not playing_card.debuff and playing_card:get_id() == 13 then
                count = count + (JokerDisplay.calculate_card_triggers and JokerDisplay.calculate_card_triggers(playing_card, nil, true) or 1)
            end
        end
    end
    return count
end

local function rookidee_def()
    return {
        text = {
            { text = "+", colour = G.C.MULT },
            { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
        },
        text_config = { colour = G.C.MULT },
        calc_function = function(card)
            local e = card.ability and card.ability.extra or {}
            card.joker_display_values.mult = held_king_count() * (e.mult or 0)
        end,
    }
end

local function xmult_def()
    local x_color = { G.C.MULT[1], G.C.MULT[2], G.C.MULT[3], 0 }
    return {
        text = {
            {
                border_nodes = {
                    { ref_table = "card.joker_display_values", ref_value = "x_text" },
                },
                border_colour = x_color,
            },
        },
        text_config = { colour = G.C.WHITE },
        calc_function = function(card)
            local e = card.ability and card.ability.extra or {}
            local v = card.joker_display_values
            local n = held_king_count()
            local x = n > 0 and ((e.xmult or 1) ^ n) or 1
            v.x_text = n > 0 and ("X" .. fmt(x)) or ""
            x_color[4] = v.x_text ~= "" and 1 or 0
        end,
    }
end

return {
    dict = {
        ["@j_lovely_rookidee"] = rookidee_def(),
        ["@j_lovely_corvisquire"] = xmult_def(),
        ["@j_lovely_corviknight"] = xmult_def(),
        ["@j_lovely_gmax_corviknight"] = xmult_def(),
    },
}