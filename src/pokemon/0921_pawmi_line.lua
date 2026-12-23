local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function is_odd_number_card(card)
    if not card or card.debuff then return false end
    local id = card.get_id and card:get_id()
    return type(id) == "number" and id >= 2 and id <= 10 and id % 2 == 1
end

local function energy_type(card)
    local center = card and card.config and card.config.center
    return (center and center.ptype)
        or (pokermon.get_type and pokermon.get_type(card))
        or "Colorless"
end

local function clear_leftmost_negative(host)
    local target = G.jokers and G.jokers.cards and G.jokers.cards[1]
    if not target then return end

    if host then
        card_eval_status_text(host, "extra", nil, nil, nil, {
            message = shout_text("lovely_revival", "复生祈祷！"),
            colour = G.C.CHIPS,
        })
    end

    if target.debuff then
        if SMODS.debuff_card then
            SMODS.debuff_card(target, false, "lovely_pawmot")
        else
            target.debuff = false
        end
        target:juice_up(0.3, 0.3)
    end

    if pokermon.energy and pokermon.energy.increase then
        pokermon.energy.increase(target, energy_type(target), 1, false)
    end
end

local function add_granted_chips(card, amount, options)
    local e = card.ability.extra
    e.total = (e.total or 0) + amount

    if options.cleanse_step then
        local cleanse_step = options.cleanse_step
        while e.total >= ((e.cleanse_milestones or 0) + 1) * cleanse_step do
            e.cleanse_milestones = (e.cleanse_milestones or 0) + 1
            clear_leftmost_negative(card)
        end
    end
end

local function odd_card_chips(card, context, options)
    if not (context.individual and context.cardarea == G.play and is_odd_number_card(context.other_card)) then return nil end

    local amount = options.chip_gain
    local ability = context.other_card.ability
    ability.perma_bonus = (ability.perma_bonus or 0) + amount
    if not context.blueprint then
        local scored = context.other_card.get_chip_bonus and context.other_card:get_chip_bonus() or 0
        if scored <= 0 then scored = amount end
        add_granted_chips(card, scored, options)
    end

    return {
        message = "+" .. number_format(amount),
        colour = G.C.CHIPS,
        card = context.other_card,
    }
end

local pawmi = {
    name = "pawmi",
    designer = "Licaiwei",
    config = {extra = {chip_gain = 5, permanent_gain = true, rounds = 0}, evo_rqmt = 4},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {
            e.chip_gain,
            math.max(0, self.config.evo_rqmt - (e.rounds or 0)),
        }}
    end,
    load = function(self, card)
        local e = card.ability.extra
        if not e.permanent_gain then e.chip_gain = e.chip_gain / 2 end
        e.permanent_gain = true
    end,
    rarity = 3,
    cost = 5,
    gen = 9,
    stage = "Basic",
    ptype = "Lightning",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local result = odd_card_chips(card, context, {chip_gain = card.ability.extra.chip_gain})
        if result then return result end

        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            card.ability.extra.rounds = (card.ability.extra.rounds or 0) + 1
        end

        local evolution = pokermon.scaling_evo(self, card, context, "j_lovely_pawmo",
            card.ability.extra.rounds or 0, self.config.evo_rqmt)
        if evolution then
            return evolution
        end
    end,
    attributes = {"chips", "scaling_evo"},
}

local pawmo = {
    name = "pawmo",
    designer = "Licaiwei",
    config = {
        extra = {
            chip_gain = 10, permanent_gain = true,
            total = 0,
        },
        evo_rqmt = 1000,
    },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {
            e.chip_gain,
            e.total or 0,
            self.config.evo_rqmt,
        }}
    end,
    load = function(self, card)
        local e = card.ability.extra
        if not e.permanent_gain then e.chip_gain = e.chip_gain * 2 / 3 end
        e.permanent_gain = true
    end,
    rarity = "poke_safari",
    cost = 7,
    gen = 9,
    stage = "One",
    ptype = "Lightning",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local result = odd_card_chips(card, context, {
            chip_gain = e.chip_gain,
        })
        if result then return result end

        return pokermon.scaling_evo(self, card, context, "j_lovely_pawmot",
            e.total or 0, self.config.evo_rqmt)
    end,
    attributes = {"chips", "perma_bonus", "scaling_evo"},
}

local pawmot = {
    name = "pawmot",
    designer = "Licaiwei",
    config = {
        extra = {
            chip_gain = 20,
            total = 0,
            cleanse_step = 1000,
            cleanse_milestones = 0,
        },
    },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {
            e.chip_gain,
            e.total or 0,
        }}
    end,
    rarity = "poke_safari",
    cost = 9,
    gen = 9,
    stage = "Two",
    ptype = "Lightning",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local result = odd_card_chips(card, context, {
            chip_gain = e.chip_gain,
            cleanse_step = e.cleanse_step,
        })
        if result then return result end

    end,
    attributes = {"chips", "perma_bonus", "energy"},
}

return {
    name = "Pawmi Line",
    enabled = true,
    list = {pawmi, pawmo, pawmot},
}
