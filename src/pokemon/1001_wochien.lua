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

local wochien = {
    name = "wochien",
    pokermon_sprite = "wochien",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = 4, dollars = 5, escale = 0.5 } },
    rarity = 4,
    cost = 8,
    gen = 9,
    stage = "Legendary",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "mult", "scaling", "modify_card", "economy" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        return { vars = {
            fmt_num(e.mult or 0),
            fmt_num(e.mult_mod or self.config.extra.mult_mod),
            fmt_num(e.dollars or self.config.extra.dollars),
        } }
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local d = self.config.extra
        e.mult = e.mult or d.mult or 0
        e.mult_mod = e.mult_mod or d.mult_mod
        e.dollars = e.dollars or d.dollars
        e.money_due = e.money_due or 0

        if context.first_hand_drawn and not context.blueprint then
            local n = convert_hand("wochien", "m_lucky")
            if n > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_wochien_ex", "灾祸之简！"), colour = G.C.MULT })
            end
            return
        end

        if context.individual and context.cardarea == G.play and not context.blueprint then
            local c = context.other_card
            if SMODS.has_enhancement(c, 'm_lucky') then
                e.mult = e.mult + e.mult_mod
                e.money_due = e.money_due + e.dollars
                e.pending_remove = e.pending_remove or {}
                e.pending_remove[#e.pending_remove + 1] = c
            end
        end

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local lucky = false
            for _, c in ipairs(context.scoring_hand or {}) do
                if SMODS.has_enhancement(c, 'm_lucky') then lucky = true break end
            end
            if (e.mult or 0) > 0 or (e.money_due or 0) > 0
                or (lucky and (e.mult_mod or 0) > 0) then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_disaster_ex", "大灾难！"), colour = G.C.MULT })
            end
        end

        if context.joker_main then
            local ret = {}
            if (e.mult or 0) > 0 then ret.mult = e.mult end
            if (e.money_due or 0) > 0 then ret.dollars = e.money_due end
            e.money_due = 0
            return ret
        end

        if context.after and not context.blueprint then
            local list = e.pending_remove
            e.pending_remove = nil
            if list then
                for _, c in ipairs(list) do
                    if c and c.set_ability and SMODS.has_enhancement(c, 'm_lucky') then
                        c:set_ability(G.P_CENTERS.c_base, nil, true)
                        c:juice_up(0.3, 0.5)
                    end
                end
            end
        end
    end,
}

return {
    name = "WochienCard",
    enabled = true,
    list = { wochien },
    family = {},
}
