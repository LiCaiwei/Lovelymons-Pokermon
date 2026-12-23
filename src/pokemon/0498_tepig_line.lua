local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function rank_value(card)
    if not card or card.debuff or not card.base then return 0 end
    if SMODS.has_no_rank and SMODS.has_no_rank(card) then return 0 end
    return card.base.nominal or 0
end

local function can_lower_rank(card)
    if not card or not card.base or not card.base.value then return false end
    local rank = SMODS.Ranks and SMODS.Ranks[card.base.value]
    if not rank or not rank.prev or next(rank.prev) == nil then return false end
    if rank.prev_behavior and rank.prev_behavior.ignore then return false end
    return true
end

local function lower_rank(card)
    if not can_lower_rank(card) then return false end
    local old_id = card.base.id
    SMODS.modify_rank(card, -1)
    return card.base and card.base.id ~= old_id
end

local function change_hand_size(card, delta)
    if G.hand and G.hand.change_size then
        G.hand:change_size(delta)
    end
end

local function grow_hand(self, card)
    change_hand_size(card, card.ability.extra.h_size or 0)
end

local function shrink_hand(self, card)
    change_hand_size(card, -(card.ability.extra.h_size or 0))
end

local function leftmost_held_rank()
    local target = G.hand and G.hand.cards and G.hand.cards[1]
    return target, rank_value(target)
end

local function current_twos()
    local count = 0
    for _, area in ipairs({ G.hand, G.play }) do
        for _, card in ipairs(area and area.cards or {}) do
            if rank_value(card) > 0 and card.base.id == 2 then
                count = count + 1
            end
        end
    end
    return count
end

local function all_visible_cards(context)
    local result = {}
    local seen = {}

    local function add_card(card)
        if card and not seen[card] then
            seen[card] = true
            result[#result + 1] = card
        end
    end

    if G.hand and G.hand.cards then
        for _, card in ipairs(G.hand.cards) do
            add_card(card)
        end
    end

    if G.play and G.play.cards then
        for _, card in ipairs(G.play.cards) do
            add_card(card)
        end
    end

    if context then
        for _, key in ipairs({ "full_hand", "scoring_hand" }) do
            local cards = context[key]
            if cards then
                for _, card in ipairs(cards) do
                    add_card(card)
                end
            end
        end
    end

    return result
end

local function lower_pending(card)
    local target = card.lovely_lower_target
    card.lovely_lower_target = nil
    if target and not target.removed and not target.gone then
        lower_rank(target)
    end
end

local tepig = {
    name = "tepig",
    designer = "Licaiwei",
    config = { extra = { h_size = 1, mult_per_rank = 1, triggers = 0 }, evo_rqmt = 15 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = {
            e.h_size,
            e.mult_per_rank or 1,
            math.max(0, self.config.evo_rqmt - (e.triggers or 0)),
        } }
    end,
    rarity = 2,
    cost = 4,
    gen = 5,
    stage = "Basic",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret

        if context.joker_main then
            local target, value = leftmost_held_rank()
            if target and value > 0 then
                if not context.blueprint then
                    e.triggers = (e.triggers or 0) + 1
                end
                ret = { mult = value * (e.mult_per_rank or 1) }
            end
        end

        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_pignite",
            e.triggers or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = grow_hand,
    remove_from_deck = shrink_hand,
    attributes = { "hands", "mult", "scaling", "scaling_evo" },
}

local pignite = {
    name = "pignite",
    designer = "Licaiwei",
    config = { extra = { h_size = 1, mult_per_rank = 2, triggers = 0 }, evo_rqmt = 15 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = {
            e.h_size,
            e.mult_per_rank or 2,
            math.max(0, self.config.evo_rqmt - (e.triggers or 0)),
        } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 5,
    stage = "One",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret

        if context.joker_main then
            local target, value = leftmost_held_rank()
            if target and value > 0 then
                if not context.blueprint then
                    e.triggers = (e.triggers or 0) + 1
                    card.lovely_lower_target = target
                end
                ret = { mult = value * (e.mult_per_rank or 2) }
            end
        end

        if context.after and context.cardarea == G.jokers and not context.blueprint then
            lower_pending(card)
        end

        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_emboar",
            e.triggers or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = grow_hand,
    remove_from_deck = shrink_hand,
    attributes = { "hands", "mult", "scaling", "scaling_evo" },
}

local emboar = {
    name = "emboar",
    designer = "Licaiwei",
    config = {
        extra = {
            h_size = 1,
            mult_per_rank = 2,
            x_per_lower = 0.1,
            lower_count = 0,
        },
    },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        local lower_count = e.lower_count or 0
        local x_mult = math.floor((1 + lower_count * (e.x_per_lower or 0.1)) * 100 + 0.5) / 100
        return { vars = {
            e.h_size,
            e.mult_per_rank or 2,
            e.x_per_lower or 0.1,
            lower_count,
            x_mult,
        } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 5,
    stage = "Two",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    megas = { "mega_emboar" },
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local target, value = leftmost_held_rank()
            if target and value > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_emboar_ex", "闪焰冲锋！"), colour = G.C.MULT })
            end
        end

        if context.joker_main then
            local target, value = leftmost_held_rank()
            if target and value > 0 then
                if not context.blueprint then
                    card.lovely_lower_target = target
                end
                return {
                    mult = value * (e.mult_per_rank or 2),
                    x_mult = 1 + (e.lower_count or 0) * (e.x_per_lower or 0.1),
                }
            end
        end

        if context.after and context.cardarea == G.jokers and not context.blueprint then
            local target = card.lovely_lower_target
            card.lovely_lower_target = nil
            if target and not target.removed and not target.gone and lower_rank(target) then
                e.lower_count = (e.lower_count or 0) + 1
            end
        end
    end,
    add_to_deck = grow_hand,
    remove_from_deck = shrink_hand,
    attributes = { "hands", "mult", "xmult" },
}

local mega_emboar = {
    name = "mega_emboar",
    designer = "Licaiwei",
    config = { extra = { h_size = 2, x_per_two = 2, escale = 0.25 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        local twos = current_twos()
        return { vars = {
            e.h_size,
            e.x_per_two or 2,
            twos,
            (e.x_per_two or 2) ^ twos,
        } }
    end,
    rarity = "poke_mega",
    cost = 12,
    gen = 5,
    stage = "Mega",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local total = 0
            for _, target in ipairs(all_visible_cards(context)) do
                total = total + rank_value(target)
            end
            if total > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_emboar_ex", "闪焰冲锋！"), colour = G.C.MULT })
            end
        end

        if context.joker_main then
            local total = 0
            local twos = 0
            local targets = {}
            for _, target in ipairs(all_visible_cards(context)) do
                local value = rank_value(target)
                if value > 0 then
                    total = total + value
                    targets[#targets + 1] = target
                    if target.base.id == 2 then twos = twos + 1 end
                end
            end

            if total > 0 or twos > 0 then
                if not context.blueprint then
                    card.lovely_lower_targets = targets
                end
                return {
                    mult = total,
                    Xmult_mod = (e.x_per_two or 2) ^ twos,
                }
            end
        end

        if context.after and context.cardarea == G.jokers and not context.blueprint then
            local targets = card.lovely_lower_targets or {}
            card.lovely_lower_targets = nil
            for _, target in ipairs(targets) do
                if target and not target.removed and not target.gone then
                    lower_rank(target)
                end
            end
        end
    end,
    add_to_deck = grow_hand,
    remove_from_deck = shrink_hand,
    attributes = { "hands", "mult", "xmult" },
}

return {
    name = "Tepig Family",
    enabled = true,
    list = { tepig, pignite, emboar, mega_emboar },
}
