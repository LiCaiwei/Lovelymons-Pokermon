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

local chienpao = {
    name = "chienpao",
    pokermon_sprite = "chienpao",
    designer = "Licaiwei&Hans",
    config = { extra = { Xmult = 1, Xmult_mod = 0.15, chips = 0, chip_mod = 30, escale = 0.5 } },
    rarity = 4,
    cost = 8,
    gen = 9,
    stage = "Legendary",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "xmult", "chips", "scaling" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        return { vars = {
            fmt_num(e.Xmult or self.config.extra.Xmult),
            fmt_num(e.Xmult_mod or self.config.extra.Xmult_mod),
            fmt_num(e.chips or 0),
            fmt_num(e.chip_mod or self.config.extra.chip_mod),
        } }
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local d = self.config.extra
        e.Xmult = e.Xmult or d.Xmult or 1
        e.Xmult_mod = e.Xmult_mod or d.Xmult_mod
        e.chips = e.chips or d.chips or 0
        e.chip_mod = e.chip_mod or d.chip_mod
        if context.first_hand_drawn and not context.blueprint then
            local n = convert_hand("chienpao", "m_glass")
            if n > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_chienpao_ex", "灾祸之剑！"), colour = G.C.CHIPS })
            end
            return
        end
        if context.individual and context.cardarea == G.play and not context.blueprint then
            if SMODS.has_enhancement(context.other_card, 'm_glass') then
                e.Xmult = e.Xmult + e.Xmult_mod
            end
        end
        if context.remove_playing_cards and context.removed and not context.blueprint then
            local broke = 0
            for _, c in ipairs(context.removed) do
                if SMODS.has_enhancement(c, 'm_glass') and (c.shattered or (c.ability and c.ability.shattered)) then
                    broke = broke + 1
                end
            end
            if broke > 0 then
                e.chips = e.chips + e.chip_mod * broke
                card_eval_status_text(card, 'extra', nil, nil, nil, {
                    message = "+" .. fmt_num(e.chip_mod * broke),
                    colour = G.C.CHIPS,
                })
            end
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local glass = false
            for _, c in ipairs(context.scoring_hand or {}) do
                if SMODS.has_enhancement(c, 'm_glass') then glass = true break end
            end
            if (e.chips or 0) > 0 or (e.Xmult or 1) ~= 1 or glass then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_disaster_ex", "大灾难！"), colour = G.C.CHIPS })
            end
        end
        if context.joker_main then
            local ret = {}
            if (e.chips or 0) > 0 then ret.chips = e.chips end
            if (e.Xmult or 1) ~= 1 then ret.x_mult = e.Xmult end
            return ret
        end
    end,
}

return {
    name = "ChienpaoCard",
    enabled = true,
    list = { chienpao },
    family = {},
}
