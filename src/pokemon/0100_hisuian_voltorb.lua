local VOLLEY = "j_lovely_hisuian_voltorb"
local BALL = "j_lovely_hisuian_electrode"

local function raw_is_unenhanced(c)
    return c and c.config and c.config.center == G.P_CENTERS.c_base and not c.debuff
end

local function exhaust(card)
    local e = card.ability and card.ability.extra
    if not e or e.exhausted then return end
    e.exhausted = true
    G.E_MANAGER:add_event(Event({
        trigger = "after",
        delay = 0.1,
        blocking = false,
        func = function()
            if card and card.ability then card:set_debuff(true) end
            return true
        end,
    }))
end

local raw_calculate_context = SMODS.calculate_context
SMODS.calculate_context = function(context, ...)
    local r1, r2, r3 = raw_calculate_context(context, ...)
    if context and context.end_of_round and not context.individual and not context.repetition then
        for _, key in ipairs({ VOLLEY, BALL }) do
            for _, c in ipairs(SMODS.find_card(key, true)) do
                local e = c.ability and c.ability.extra
                if e and e.exhausted then
                    e.exhausted = false
                    c:set_debuff(false)
                end
            end
        end
    end
    return r1, r2, r3
end

local function score_hand(self, card, context, limit)
    local e = card.ability.extra
    if context.blueprint or e.exhausted then return end
    if context.before and context.cardarea == G.jokers then
        e.hand_mult = nil
        if not pokermon.volatile_active(self, card, e.volatile) then return end
        local converted = 0
        local will_boom = false
        for _, c in ipairs(context.scoring_hand or {}) do
            if c and not c.debuff then will_boom = true end
            if limit and converted >= limit then break end
            if raw_is_unenhanced(c) then
                c:set_ability(G.P_CENTERS.m_poke_seed, nil, true)
                c:juice_up(0.3, 0.5)
                converted = converted + 1
            end
        end
        if will_boom then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_boom_ex"), colour = G.C.MULT })
        end
    elseif context.individual and context.cardarea == G.play
        and context.other_card and not context.other_card.debuff then
        -- Roll once on the first scored card, even if no seeds were created.
        if not e.hand_mult then
            if not pokermon.volatile_active(self, card, e.volatile) then return end
            e.hand_mult = e.mult
            if e.odds_den and pseudorandom(pseudoseed("lovely_hisuian_electrode")) < e.odds_num / e.odds_den then
                e.hand_mult = e.hand_mult * 2
            end
        end
        return { mult = e.hand_mult, card = context.other_card }
    elseif context.joker_main and e.hand_mult then
        e.hand_mult = nil
        exhaust(card)
    elseif context.after then
        e.hand_mult = nil
    end
end

local hisuian_voltorb = {
    name = "hisuian_voltorb",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 6, exhausted = false, volatile = "left" } },
    rarity = 1,
    cost = 4,
    gen = 1,
    stage = "Basic",
    ptype = "Grass",
    item_req = "leafstone",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        if pokermon_config.detailed_tooltips then
            if G.P_CENTERS.m_poke_seed then
                info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
            end
            if G.P_CENTERS.c_poke_leafstone then
                info_queue[#info_queue + 1] = G.P_CENTERS.c_poke_leafstone
            end
        end
        return { vars = { (e.mult or 6) } }
    end,
    calculate = function(self, card, context)
        return score_hand(self, card, context, 2) or pokermon.item_evo(self, card, context, BALL)
    end,
}

local hisuian_electrode = {
    name = "hisuian_electrode",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 12, odds_num = 1, odds_den = 2, exhausted = false, volatile = "left" } },
    rarity = "poke_safari",
    cost = 10,
    gen = 1,
    stage = "One",
    ptype = "Grass",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        if pokermon_config.detailed_tooltips and G.P_CENTERS.m_poke_seed then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
        end
        return { vars = { (e.mult or 12), (e.odds_num or 1), (e.odds_den or 2) } }
    end,
    calculate = function(self, card, context)
        return score_hand(self, card, context)
    end,
}

return {
    name = "HisuianVoltorbLine",
    enabled = true,
    list = { hisuian_voltorb, hisuian_electrode },
    family = { "hisuian_voltorb", "hisuian_electrode" },
}

