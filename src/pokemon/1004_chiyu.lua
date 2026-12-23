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

local chiyu = {
    name = "chiyu",
    pokermon_sprite = "chiyu",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = 6, xmult_hand = 1.5, hits = 0 } },
    rarity = 4,
    cost = 8,
    gen = 9,
    stage = "Legendary",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "mult", "xmult", "modify_card" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        return { vars = {
            fmt_num(e.mult or 0),
            fmt_num(e.mult_mod or 6),
            fmt_num(e.xmult_hand or 1.5),
        } }
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local d = self.config.extra
        e.mult = e.mult or d.mult or 0
        e.mult_mod = e.mult_mod or d.mult_mod
        e.xmult_hand = e.xmult_hand or d.xmult_hand
        e.hits = e.hits or 0

        if context.first_hand_drawn and not context.blueprint then
            local n = convert_hand("chiyu", "m_mult")
            if n > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_chiyu_ex", "灾祸之玉！"), colour = G.C.MULT })
            end
            return
        end

        if context.joker_main and not context.blueprint then
            local scored = context.scoring_hand or (G.play and G.play.cards) or {}
            local hits = 0
            for _, c in ipairs(scored) do
                if c and not c.debuff and SMODS.has_enhancement(c, 'm_mult') then
                    hits = hits + 1
                end
            end
            e.hits = 0
            if hits > 0 then
                local gained = e.mult_mod * hits
                e.mult = e.mult + gained
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = "+" .. fmt_num(gained), colour = G.C.MULT })
            end
            local ret = {}
            if (e.mult or 0) > 0 then ret.mult = e.mult end
            if hits >= 3 then ret.x_mult = e.xmult_hand or 1.5 end
            if next(ret) then return ret end
        end
    end,
}

return {
    name = "ChiyuCard",
    enabled = true,
    list = { chiyu },
    family = {},
}
