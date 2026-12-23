local function is_tarot(c)
    return c and c.ability and c.ability.set == 'Tarot'
end

local function tarot_held()
    local n = 0
    for _, c in ipairs((G.consumeables and G.consumeables.cards) or {}) do
        if is_tarot(c) then n = n + 1 end
    end
    return n
end

local function grow_slot(self, card, from_debuff)
    G.consumeables.config.card_limit = G.consumeables.config.card_limit + 1
end

local function shrink_slot(self, card, from_debuff)
    G.consumeables.config.card_limit = G.consumeables.config.card_limit - 1
end

local function random_tarot_key(seed, avoid_key)
    local pool = get_current_pool("Tarot", nil, nil, seed)
    local candidates = {}
    for _, key in ipairs(pool or {}) do
        local center = G.P_CENTERS[key]
        if center and center.set == "Tarot" and key ~= avoid_key then
            candidates[#candidates + 1] = key
        end
    end
    if #candidates == 0 then return "c_fool" end
    local index = math.floor(pseudorandom(seed) * #candidates) + 1
    return candidates[index]
end

local function give_random_tarot(card, seed, negative, avoid_key)
    if not (G.consumeables and G.consumeables.config) then return end
    local buffer = G.GAME.consumeable_buffer or 0
    if not negative and #G.consumeables.cards + buffer >= G.consumeables.config.card_limit then return end

    local key = random_tarot_key(seed, avoid_key)
    G.GAME.consumeable_buffer = buffer + 1
    G.E_MANAGER:add_event(Event({
        func = function()
            local created = SMODS.create_card({
                set = "Tarot",
                key = key,
                area = G.consumeables,
                key_append = seed,
            })
            if created then
                G.consumeables:emplace(created)
                if negative then
                    created:set_edition({ negative = true }, true, true)
                end
                created:juice_up(0.5, 0.5)
            end
            G.GAME.consumeable_buffer = math.max(0, (G.GAME.consumeable_buffer or 1) - 1)
            return true
        end
    }))
end

local fennekin = {
    name = "fennekin",
    designer = "Licaiwei",
    config = { extra = { c_slot = 1, mult = 8, used = 0 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.c_slot, e.mult, tarot_held(), e.used or 0, self.config.evo_rqmt } }
    end,
    rarity = 2,
    cost = 4,
    gen = 6,
    stage = "Basic",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.joker_main then
            local n = tarot_held()
            if n > 0 then ret = { mult = n * e.mult } end
        end
        if context.using_consumeable and is_tarot(context.consumeable) then
            ease_dollars(1)
            if not context.blueprint then e.used = (e.used or 0) + 1 end
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_braixen",
            e.used or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = grow_slot,
    remove_from_deck = shrink_slot,
    attributes = { "consumables", "mult", "economy", "scaling_evo" },
}

local braixen = {
    name = "braixen",
    designer = "Licaiwei",
    config = { extra = { c_slot = 1, mult = 8, used = 0 }, evo_rqmt = 10 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.c_slot, e.mult, tarot_held(), e.used or 0, self.config.evo_rqmt } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 6,
    stage = "One",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.joker_main then
            local n = tarot_held()
            if n > 0 then ret = { mult = n * e.mult } end
        end
        if context.using_consumeable and is_tarot(context.consumeable) and not context.blueprint then
            e.used = (e.used or 0) + 1
            e.mult = (e.mult or 8) + 1
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_delphox",
            e.used or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = grow_slot,
    remove_from_deck = shrink_slot,
    attributes = { "consumables", "mult", "scaling_evo" },
}

local delphox = {
    name = "delphox",
    designer = "Licaiwei",
    config = { extra = { c_slot = 1, x_mult = 1.5, tarot_round = nil, escale = 0.25 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.c_slot, e.x_mult, tarot_held() } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 6,
    stage = "Two",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    megas = { "mega_delphox" },
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local n = tarot_held()
            if n > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = localize("lovely_heat_wave"), colour = G.C.MULT })
            end
        end
        if context.joker_main then
            local n = tarot_held()
            if n > 0 then
                return { x_mult = e.x_mult ^ n }
            end
        end
        if context.using_consumeable and is_tarot(context.consumeable) and not context.blueprint
            and e.tarot_round ~= G.GAME.round then
            e.tarot_round = G.GAME.round
            local used_key = context.consumeable.config
                and context.consumeable.config.center
                and context.consumeable.config.center.key
            give_random_tarot(card, "lovely_delphox_tarot_" .. G.GAME.round .. "_" .. tostring(card.sort_id or card.unique_val or 0), false, used_key)
            card_eval_status_text(card, "extra", nil, nil, nil,
                { message = localize("lovely_nasty_plot"), colour = G.C.PURPLE })
        end
    end,
    add_to_deck = grow_slot,
    remove_from_deck = shrink_slot,
    attributes = { "xmult", "generation" },
}

local mega_delphox = {
    name = "mega_delphox",
    designer = "Licaiwei",
    config = { extra = { c_slot = 1, x_per = 0.15, x_mult = 1, tarot_round = nil } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.c_slot, e.x_per, e.x_mult or 1 } }
    end,
    rarity = "poke_mega",
    cost = 12,
    gen = 6,
    stage = "Mega",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers and not context.blueprint
            and (e.x_mult or 1) > 1 then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_psychic"), colour = G.C.MULT })
        end
        if context.using_consumeable and is_tarot(context.consumeable) and not context.blueprint then
            e.x_mult = (e.x_mult or 1) + e.x_per
            if e.tarot_round ~= G.GAME.round then
                e.tarot_round = G.GAME.round
                local used_key = context.consumeable.config
                    and context.consumeable.config.center
                    and context.consumeable.config.center.key
                give_random_tarot(card, "lovely_mega_delphox_tarot_" .. G.GAME.round .. "_" .. tostring(card.sort_id or card.unique_val or 0), true, used_key)
                card_eval_status_text(card, "extra", nil, nil, nil,
                    { message = localize("lovely_nasty_plot"), colour = G.C.PURPLE })
            end
        end
        if context.joker_main and (e.x_mult or 1) > 1 then
            return { xmult = e.x_mult }
        end
    end,
    add_to_deck = grow_slot,
    remove_from_deck = shrink_slot,
    attributes = { "xmult", "generation", "scaling" },
}

return {
    name = "Fennekin Line",
    enabled = true,
    list = { fennekin, braixen, delphox, mega_delphox },
}
