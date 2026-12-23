local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function odd_count()
    if not (JokerDisplay and JokerDisplay.evaluate_hand) then return 0 end
    local _, _, scoring = JokerDisplay.evaluate_hand()
    local count = 0
    for _, card in ipairs(scoring or {}) do
        local id = card.get_id and card:get_id()
        if not card.debuff and type(id) == "number" and id >= 2 and id <= 10 and id % 2 == 1 then
            count = count + 1
        end
    end
    return count
end

local function definition(chip_gain)
    return {
        text = {
            { ref_table = "card.joker_display_values", ref_value = "chips_text", colour = G.C.CHIPS },
        },
        calc_function = function(card)
            local e = card.ability and card.ability.extra or {}
            local chips = odd_count() * (e.chip_gain or chip_gain)
            card.joker_display_values.chips_text = chips > 0 and ("+" .. fmt(chips)) or ""
            card.joker_display_values.disabled = chips <= 0
        end,
    }
end

return {
    dict = {
        ["@j_lovely_pawmi"] = definition(5),
        ["@j_lovely_pawmo"] = definition(10),
        ["@j_lovely_pawmot"] = definition(20),
    },
}
