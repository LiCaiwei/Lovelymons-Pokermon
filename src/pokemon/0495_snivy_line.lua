local ENERGY_FIELDS = {
    per_gap = 0.4,
    x_per_gap = 1 / 3,
}

if pokermon and pokermon.energy and pokermon.energy.values then
    for field, value in pairs(ENERGY_FIELDS) do
        if pokermon.energy.values[field] == nil then
            pokermon.energy.values[field] = value
        end
    end
end

local function shout(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function max_hand_level()
    local best = 1
    for _, hand in pairs((G.GAME and G.GAME.hands) or {}) do
        local lv = hand.level or 1
        if hand.visible and lv > best then best = lv end
    end
    return best
end

local function played_gap(context)
    local hands = G.GAME and G.GAME.hands
    local hand = hands and context.scoring_name and hands[context.scoring_name]
    if not hand then return 0 end
    local gap = max_hand_level() - (hand.level or 1)
    if gap < 0 then gap = 0 end
    return gap
end

local function migrate_serperior(e)
    if not e or e.lovely_serperior_balance then return end
    if e.per_gap == 10 then e.per_gap = 5 end
    if e.x_per_gap == 0.3 then e.x_per_gap = 0.1 end
    e.lovely_serperior_balance = true
end

local function watch_planets(card, context)
    local used = context.consumeable
    if not (used and used.ability and used.ability.set == "Planet") then return end
    local e = card.ability.extra
    e.planets_used = (e.planets_used or 0) + 1
end

local function add_pack_slots(slots)
    G.GAME.modifiers.booster_choice_mod = (G.GAME.modifiers.booster_choice_mod or 0) + (slots or 0)
end

local function remove_pack_slots(slots)
    G.GAME.modifiers.booster_choice_mod = math.max(0, (G.GAME.modifiers.booster_choice_mod or 0) - (slots or 0))
end

local function add_pack_size(slots)
    G.GAME.modifiers.booster_size_mod = (G.GAME.modifiers.booster_size_mod or 0) + (slots or 0)
end

local function remove_pack_size(slots)
    G.GAME.modifiers.booster_size_mod = math.max(0, (G.GAME.modifiers.booster_size_mod or 0) - (slots or 0))
end

local snivy = {
    name = "snivy",
    inject_prefix = "poke",
    designer = "Licaiwei",
    config = { extra = { booster_size_mod = 1, mult = 10, planets_used = 0 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, card)
        local e = (card and card.ability and card.ability.extra) or self.config.extra
        return { vars = {
            e.booster_size_mod or e.booster_choice_mod or 1,
            e.mult or 10,
            math.max(0, self.config.evo_rqmt - (e.planets_used or 0)),
        } }
    end,
    rarity = 2,
    cost = 4,
    gen = 5,
    stage = "Basic",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    add_to_deck = function(self, card, from_debuff)
        add_pack_size(card.ability.extra.booster_size_mod or card.ability.extra.booster_choice_mod or 1)
    end,
    remove_from_deck = function(self, card, from_debuff)
        remove_pack_size(card.ability.extra.booster_size_mod or card.ability.extra.booster_choice_mod or 1)
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.using_consumeable and not context.blueprint then
            watch_planets(card, context)
        end

        local evo = pokermon.scaling_evo(self, card, context, "j_poke_servine",
            e.planets_used or 0, self.config.evo_rqmt)
        if evo then return evo end

        if context.joker_main and played_gap(context) > 0 then
            return { mult = e.mult or 10 }
        end
    end,
    attributes = { "mult", "booster", "planet", "condition_evo" },
}

local servine = {
    name = "servine",
    inject_prefix = "poke",
    designer = "Licaiwei",
    config = { extra = { booster_size_mod = 1, per_gap = 5, planets_used = 0 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, card)
        local e = (card and card.ability and card.ability.extra) or self.config.extra
        return { vars = {
            e.booster_size_mod or e.booster_choice_mod or 1,
            e.per_gap or 5,
            math.max(0, self.config.evo_rqmt - (e.planets_used or 0)),
        } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 5,
    stage = "One",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    add_to_deck = function(self, card, from_debuff)
        add_pack_size(card.ability.extra.booster_size_mod or card.ability.extra.booster_choice_mod or 1)
    end,
    remove_from_deck = function(self, card, from_debuff)
        remove_pack_size(card.ability.extra.booster_size_mod or card.ability.extra.booster_choice_mod or 1)
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.using_consumeable and not context.blueprint then
            watch_planets(card, context)
        end

        local evo = pokermon.scaling_evo(self, card, context, "j_poke_serperior",
            e.planets_used or 0, self.config.evo_rqmt)
        if evo then return evo end

        if context.joker_main then
            local gap = played_gap(context)
            if gap > 0 then
                local gained = gap * (e.per_gap or 5)
                if not context.blueprint then
                    card_eval_status_text(card, 'extra', nil, nil, nil,
                        { message = "+" .. tostring(gained), colour = G.C.MULT })
                end
                return { mult = gained }
            end
        end
    end,
    attributes = { "mult", "booster", "planet", "condition_evo" },
}

local serperior = {
    name = "serperior",
    inject_prefix = "poke",
    designer = "Licaiwei",
    config = { extra = { booster_size_mod = 1, per_gap = 5, x_per_gap = 0.1, level_up = 1 } },
    loc_vars = function(self, info_queue, card)
        local e = (card and card.ability and card.ability.extra) or self.config.extra
        migrate_serperior(e)
        return { vars = {
            e.booster_size_mod or 1,
            e.per_gap or 5,
            (string.format("%.2f", e.x_per_gap or 0.1):gsub("0+$", ""):gsub("%.$", "")),
            1,
        } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 5,
    stage = "Two",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    add_to_deck = function(self, card, from_debuff)
        add_pack_size(card.ability.extra.booster_size_mod)
    end,
    remove_from_deck = function(self, card, from_debuff)
        remove_pack_size(card.ability.extra.booster_size_mod)
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        migrate_serperior(e)
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local gap = played_gap(context)
            if gap > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout("lovely_snivy_ex", "飞叶风暴！"), colour = G.C.MULT })
                if (e.level_round or -1) ~= G.GAME.round
                    and context.scoring_name and G.GAME and G.GAME.hands
                    and G.GAME.hands[context.scoring_name] then
                    e.level_round = G.GAME.round
                    card.lovely_serperior_pending = context.scoring_name
                end
            end
        end
        if context.joker_main then
            local gap = played_gap(context)
            if gap > 0 then
                local mult = gap * (e.per_gap or 5)
                local x_mult = 1 + gap * (e.x_per_gap or 0.1)
                return { mult = mult, x_mult = x_mult }
            end
        end

        if context.after and not context.blueprint and card.lovely_serperior_pending then
            local hand = card.lovely_serperior_pending
            card.lovely_serperior_pending = nil
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = shout("lovely_serperior_ex", "唱反调！"), colour = G.C.MULT })
            level_up_hand(card, hand, true, 1)
        end
    end,
    attributes = { "mult", "xmult", "booster", "planet", "level_up" },
}

return {
    name = "Snivy Family",
    enabled = true,
    list = { snivy, servine, serperior },
}
