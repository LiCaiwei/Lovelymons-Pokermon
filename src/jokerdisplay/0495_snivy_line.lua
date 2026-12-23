local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function max_level()
    local best = 1
    for _, hand in pairs((G.GAME and G.GAME.hands) or {}) do
        local lv = hand.level or 1
        if hand.visible and lv > best then best = lv end
    end
    return best
end

local function selected_hand()
    if G.STATE ~= G.STATES.SELECTING_HAND or not G.hand or not G.hand.highlighted or #G.hand.highlighted == 0 then
        return nil
    end
    local text = G.FUNCS.get_poker_hand_info(G.hand.highlighted)
    if not text or text == "NULL" then return nil end
    return text
end

local function hand_gap(text)
    local hand = G.GAME and G.GAME.hands and G.GAME.hands[text]
    if not hand then return 0 end
    local gap = max_level() - (hand.level or 1)
    return gap > 0 and gap or 0
end

local function serperior_values(e)
    local per_gap = e.per_gap or 5
    local x_per_gap = e.x_per_gap or 0.1
    if per_gap == 10 then per_gap = 5 end
    if x_per_gap == 0.3 then x_per_gap = 0.1 end
    return per_gap, x_per_gap
end

local function preview_gap(card)
    local values = card.joker_display_values

    if G.STATE == G.STATES.SELECTING_HAND and G.hand and G.hand.highlighted then
        if #G.hand.highlighted > 0 then
            local text = selected_hand()
            local gap = text and hand_gap(text) or 0
            values.preview_gap = gap
            values.preview_active = true
            values.post_play = false
            values.selecting = true
            return gap
        end

        if values.selecting then
            values.preview_gap = nil
            values.preview_active = false
            values.post_play = false
            values.selecting = false
            return 0
        end

        if values.post_play then
            return values.preview_gap or 0
        end
    end

    if G.STATE == G.STATES.HAND_PLAYED or G.STATE == G.STATES.DRAW_TO_HAND then
        values.selecting = false
        values.post_play = true
        return values.preview_gap or 0
    end

    values.preview_gap = nil
    values.preview_active = false
    values.post_play = false
    values.selecting = false
    return 0
end

return {
    dict = {
        ["snivy"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local gap = preview_gap(card)
                local v = gap > 0 and (e.mult or 10) or 0
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["servine"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local gap = preview_gap(card)
                local v = gap > 0 and gap * (e.per_gap or 5) or 0
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["serperior"] = {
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
                local gap = preview_gap(card)
                local per_gap, x_per_gap = serperior_values(e)
                local v = gap * per_gap
                local xmult = gap > 0 and (1 + gap * x_per_gap) or 1
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.xmult = fmt(xmult)
                card.joker_display_values.disabled = gap <= 0
            end,
        },
    },
}
