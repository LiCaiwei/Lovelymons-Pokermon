local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    v = v:gsub("0+$", ""):gsub("%.$", "")
    return v
end

local function preview_count(card)
    local e = card.ability and card.ability.extra or {}
    if e.exhausted then return 0 end
    if pokermon and pokermon.volatile_active
        and not pokermon.volatile_active(nil, card, e.volatile or "left") then
        return 0
    end
    if G.STATE ~= G.STATES.SELECTING_HAND and G.STATE ~= G.STATES.HAND_PLAYED then return 0 end

    local scoring
    if JokerDisplay and JokerDisplay.evaluate_hand and G.hand and G.hand.highlighted then
        local ok, _, _, hand = pcall(JokerDisplay.evaluate_hand)
        if ok then scoring = hand end
    end
    if not scoring and G.hand and G.hand.highlighted and G.FUNCS.get_poker_hand_info then
        local ok, _, _, hand = pcall(function()
            return G.FUNCS.get_poker_hand_info(G.hand.highlighted)
        end)
        if ok then scoring = hand end
    end

    local n = 0
    for _, c in ipairs(scoring or {}) do
        if not c.debuff then n = n + 1 end
    end
    return n
end

return {
    dict = {
        ["@j_lovely_hisuian_voltorb"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local count = preview_count(card)
                local active = count > 0
                card.joker_display_values.mult = fmt(count * (e.hand_mult or e.mult or 6))
                card.joker_display_values.disabled = not active
            end,
        },
        ["@j_lovely_hisuian_electrode"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
                { text = " (", colour = G.C.UI.TEXT_INACTIVE },
                { ref_table = "card.joker_display_values", ref_value = "odds", colour = G.C.GREEN },
                { text = ")", colour = G.C.UI.TEXT_INACTIVE },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local count = preview_count(card)
                local active = count > 0
                card.joker_display_values.mult = fmt(count * (e.hand_mult or e.mult or 12))
                card.joker_display_values.odds = tostring(e.odds_num or 1) .. "/" .. tostring(e.odds_den or 2)
                card.joker_display_values.disabled = not active
            end,
        },
    },
}
