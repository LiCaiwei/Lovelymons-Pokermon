local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function fmt_num(v)
    local s = string.format("%.2f", (v or 0) + 1e-9)
    return (s:gsub("0+$", ""):gsub("%.$", ""))
end

local function convert_hand(tag, center_key)
    local hand = (G.hand and G.hand.cards) or {}
    local pool = {}
    for _, c in ipairs(hand) do
        if not SMODS.has_enhancement(c, center_key) then pool[#pool + 1] = c end
    end
    local n = math.floor(#pool / 4)
    if n == 0 then return 0 end
    local base = tostring((G.GAME and G.GAME.round) or 0) .. "_" ..
        tostring((G.GAME and G.GAME.blind_on_deck) or "")
    local changed = 0
    for i = 1, n do
        if #pool == 0 then break end
        local r = pseudorandom("lovely_" .. tag .. "_" .. base .. "_" .. i)
        local idx = math.floor(r * #pool) + 1
        if idx > #pool then idx = #pool end
        local target = table.remove(pool, idx)
        if target then
            target:set_ability(G.P_CENTERS[center_key], nil, true)
            target:juice_up(0.3, 0.5)
            changed = changed + 1
        end
    end
    return changed
end

local function all_stone(played)
    if not played or #played == 0 then return false end
    for _, c in ipairs(played) do
        if not SMODS.has_enhancement(c, 'm_stone') then return false end
    end
    return true
end

local tinglu = {
    name = "tinglu",
    pokermon_sprite = "tinglu",
    designer = "Licaiwei&Hans",
    config = { extra = { chips = 0, chip_mod = 25, all_stone_bonus = 50, escale = 0.5 } },
    rarity = 4,
    cost = 8,
    gen = 9,
    stage = "Legendary",
    ptype = "Earth",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "chips", "scaling", "destroy_card" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        return { vars = {
            fmt_num(e.chips or 0),
            fmt_num(e.chip_mod or self.config.extra.chip_mod),
            fmt_num(e.all_stone_bonus or self.config.extra.all_stone_bonus),
        } }
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local d = self.config.extra
        e.chips = e.chips or d.chips or 0
        e.chip_mod = e.chip_mod or d.chip_mod
        e.all_stone_bonus = e.all_stone_bonus or d.all_stone_bonus
        if context.first_hand_drawn and not context.blueprint then
            local n = convert_hand("tinglu", "m_stone")
            if n > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_tinglu_ex", "灾祸之鼎！"), colour = G.C.CHIPS })
            end
            return
        end
        if context.individual and context.cardarea == G.play and not context.blueprint then
            if SMODS.has_enhancement(context.other_card, 'm_stone') then
                e.chips = e.chips + e.chip_mod
            end
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local played = (G.play and G.play.cards) or context.full_hand or {}
            local bonus = all_stone(played) and e.all_stone_bonus or 0
            local chips = (e.chips or 0) + bonus
            if chips > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_disaster_ex", "大灾难！"), colour = G.C.CHIPS })
            end
        end
        if context.joker_main then
            local played = (G.play and G.play.cards) or context.full_hand or {}
            local bonus = all_stone(played) and e.all_stone_bonus or 0
            local chips = e.chips + bonus
            return { chips = chips }
        end
        if context.after and not context.blueprint and context.main_eval then
            local played = (G.play and G.play.cards) or {}
            if all_stone(played) then
                local list = {}
                for _, c in ipairs(played) do list[#list + 1] = c end
                for _, c in ipairs(list) do
                    if c.area then
                        pokermon.remove_card(c, card)
                    end
                end
            end
        end
    end,
}

return {
    name = "TingluCard",
    enabled = true,
    list = { tinglu },
    family = {},
}
