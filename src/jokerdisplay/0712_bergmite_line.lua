local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function is_stone(c)
    return c and SMODS.has_enhancement(c, "m_stone")
end

local function is_steel(c)
    return c and SMODS.has_enhancement(c, "m_steel")
end

local function hand_counts()
    local stone, steel = 0, 0
    for _, c in ipairs((G.hand and G.hand.cards) or {}) do
        if is_stone(c) then stone = stone + 1 end
        if is_steel(c) then steel = steel + 1 end
    end
    return stone, steel
end

return {
    dict = {
        ["@j_lovely_bergmite"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local stone, steel = hand_counts()
                local v = (e.chips or 50) + (stone + steel) * (e.per or 25)
                card.joker_display_values.chips = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_avalugg"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local stone, steel = hand_counts()
                local v = (e.chips or 100) + (stone + steel) * (e.per or 50)
                card.joker_display_values.chips = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_hisuian_avalugg"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local stone, steel = hand_counts()
                local v = (e.chips or 100) + (stone + steel) * (e.per or 50)
                card.joker_display_values.chips = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
    },
}
