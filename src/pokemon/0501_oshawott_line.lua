local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function is_hazard(c)
    return c and SMODS.has_enhancement(c, "m_poke_hazard")
end

local function play_index(target)
    for i, c in ipairs((G.play and G.play.cards) or {}) do
        if c == target then return i end
    end
end

local function hazard_neighbours(target, range)
    local i = play_index(target)
    if not i then return 0 end
    local n = 0
    for d = -range, range do
        if d ~= 0 then
            local c = G.play.cards[i + d]
            if is_hazard(c) then n = n + 1 end
        end
    end
    return n
end

local function count_hazard(list)
    local n = 0
    for _, c in ipairs(list or {}) do
        if is_hazard(c) then n = n + 1 end
    end
    return n
end

local function hazard_info(info_queue)
    info_queue[#info_queue + 1] = { set = "Other", key = "hazard_level", vars = pokermon.get_hazard_level_vars() }
    if G.P_CENTERS and G.P_CENTERS.m_poke_hazard then
        info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_hazard
    end
end

local function hazard_up(self, card, from_debuff)
    pokermon.change_hazard_level(card.ability.extra.hazard_level or 1)
end

local function hazard_down(self, card, from_debuff)
    pokermon.change_hazard_level(-(card.ability.extra.hazard_level or 1))
end

local function count_scored(card, hazard_card)
    local e = card.ability.extra
    local seen = card.lovely_hazard_seen
    if not seen then
        seen = {}
        card.lovely_hazard_seen = seen
    end
    if seen[hazard_card] then return end
    seen[hazard_card] = true
    e.scored = (e.scored or 0) + 1
end

local function migrate_mult(e, key)
    if not e[key] then
        e.mult = math.max(0, (e.mult or 10) - 5)
        e[key] = true
    end
end

local oshawott = {
    name = "oshawott",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, mult = 10, rounds = 0 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        return { vars = { e.hazard_level, e.mult, math.max(0, self.config.evo_rqmt - (e.rounds or 0)) } }
    end,
    rarity = 2,
    cost = 4,
    gen = 5,
    stage = "Basic",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.before and context.cardarea == G.jokers then
            card.lovely_oshawott_shout = false
            if not context.blueprint and (e.mult or 0) > 0
                and count_hazard(context.scoring_hand or context.full_hand) > 0 then
                card.lovely_oshawott_shout = true
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = shout_text("lovely_oshawott_ex", "贝壳刃！"),
                    colour = G.C.MULT,
                })
            end
        end
        if context.individual and context.cardarea == G.play and is_hazard(context.other_card) then
            ret = { mult = e.mult }
        end
        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            e.rounds = (e.rounds or 0) + 1
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_dewott",
            e.rounds or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = hazard_up,
    remove_from_deck = hazard_down,
    attributes = { "hazards", "mult", "scaling", "scaling_evo" },
}

local dewott = {
    name = "dewott",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, mult = 5, mult_v2 = true, scored = 0, discarded = 0 }, evo_rqmt = 15, evo_discard = 15 },
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        migrate_mult(e, "mult_v2")
        return { vars = {
            e.hazard_level,
            e.mult,
            e.scored or 0,
            self.config.evo_rqmt,
            e.discarded or 0,
            self.config.evo_discard,
        } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 5,
    stage = "One",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        migrate_mult(e, "mult_v2")
        if context.before and context.cardarea == G.jokers then
            card.lovely_hazard_seen = {}
            card.lovely_oshawott_shout = false
            if not context.blueprint and (e.mult or 0) > 0
                and count_hazard(context.scoring_hand or context.full_hand) > 0 then
                card.lovely_oshawott_shout = true
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = shout_text("lovely_oshawott_ex", "贝壳刃！"),
                    colour = G.C.MULT,
                })
            end
        end
        if context.repetition and context.cardarea == G.play then
            local i = play_index(context.other_card)
            if i and i > 1 and not is_hazard(context.other_card) and is_hazard(G.play.cards[i - 1]) then
                return { repetitions = 1 }
            end
        end
        local ret
        if context.individual and context.cardarea == G.play and is_hazard(context.other_card) then
            if not context.blueprint then
                count_scored(card, context.other_card)
            end
            ret = { mult = e.mult }
        end
        if context.pre_discard and context.full_hand and not context.blueprint then
            local n = count_hazard(context.full_hand)
            if n > 0 then
                e.discarded = (e.discarded or 0) + n
            end
        end
        if context.after and context.cardarea == G.jokers then
            card.lovely_hazard_seen = nil
        end
        local target
        if (e.discarded or 0) >= self.config.evo_discard then
            target = "j_lovely_hisuian_samurott"
        elseif (e.scored or 0) >= self.config.evo_rqmt then
            target = "j_lovely_samurott"
        end
        if target and pokermon.can_evolve(self, card, context, target) then
            ret = ret or {}
            ret.message = pokermon.evolve(card, target)
        end
        if target and pokermon.can_evolve(self, card, context, target, true) and e.juiced_target ~= target then
            e.juiced_target = target
            local eval = function(c)
                local x = c.ability.extra
                local cfg = c.config.center.config
                local cur
                if (x.discarded or 0) >= (cfg.evo_discard or 15) then
                    cur = "j_lovely_hisuian_samurott"
                elseif (x.scored or 0) >= (cfg.evo_rqmt or 15) then
                    cur = "j_lovely_samurott"
                end
                return x.juiced_target == target and cur == target
                    and not next(SMODS.find_card("j_poke_everstone"))
            end
            juice_card_until(card, eval, true)
        end
        return ret
    end,
    add_to_deck = hazard_up,
    remove_from_deck = hazard_down,
    attributes = { "hazards", "mult", "retrigger", "scaling_evo" },
}

local samurott = {
    name = "samurott",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, mult = 5, samurott_mult_v2 = true, Xmult = 1.5 } },
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        migrate_mult(e, "samurott_mult_v2")
        return { vars = { e.hazard_level, e.mult, e.Xmult } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 5,
    stage = "Two",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        migrate_mult(e, "samurott_mult_v2")
        if context.repetition and context.cardarea == G.play then
            local n = hazard_neighbours(context.other_card, 1)
            if not is_hazard(context.other_card) and n > 0 then
                return { repetitions = n }
            end
        end
        if context.individual and context.cardarea == G.play then
            if is_hazard(context.other_card) then
                return { mult = e.mult }
            elseif hazard_neighbours(context.other_card, 1) >= 2 then
                return { x_mult = e.Xmult, colour = G.C.MULT }
            end
        end
    end,
    add_to_deck = hazard_up,
    remove_from_deck = hazard_down,
    attributes = { "hazards", "mult", "xmult", "retrigger" },
}

local hisuian_samurott = {
    name = "hisuian_samurott",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, mult = 0, mult_mod = 3, x_per = 0.75, x_round = 0 } },
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        local x = 1 + (e.x_round or 0)
        return { vars = { e.hazard_level, e.mult_mod, e.mult or 0, e.x_per, x } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 5,
    stage = "Two",
    ptype = "Dark",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if not context.blueprint and not context.retrigger_joker then
            if context.pre_discard and context.full_hand then
                local n = count_hazard(context.full_hand)
                if n > 0 then
                    e.mult = (e.mult or 0) + n * e.mult_mod
                    card_eval_status_text(card, "extra", nil, nil, nil,
                        { message = shout_text("lovely_hisuian_samurott_ex", "秘剑·千重涛！"), colour = G.C.MULT })
                end
            elseif context.remove_playing_cards and context.removed then
                local n = count_hazard(context.removed)
                if n > 0 then
                    e.x_round = (e.x_round or 0) + n * e.x_per
                    card_eval_status_text(card, "extra", nil, nil, nil,
                        { message = shout_text("lovely_hisuian_samurott_ex", "秘剑·千重涛！"), colour = G.C.MULT })
                end
            end
        end
        if context.joker_main then
            local ret = {}
            local mult = e.mult or 0
            local x = 1 + (e.x_round or 0)
            if mult ~= 0 then ret.mult = mult end
            if x > 1 then ret.x_mult = x end
            if next(ret) then return ret end
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        pokermon.change_hazard_max(card.ability.extra.hazard_level or 1)
        hazard_up(self, card, from_debuff)
    end,
    remove_from_deck = function(self, card, from_debuff)
        hazard_down(self, card, from_debuff)
        pokermon.change_hazard_max(-(card.ability.extra.hazard_level or 1))
    end,
    attributes = { "hazards", "mult", "xmult" },
}

return {
    name = "Oshawott Family",
    enabled = true,
    list = { oshawott, dewott, samurott, hisuian_samurott },
}
