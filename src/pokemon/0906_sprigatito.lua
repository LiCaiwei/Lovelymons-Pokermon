local suit_types = {
    Hearts   = "Fire",
    Diamonds = "Earth",
    Clubs    = "Grass",
    Spades   = "Dark",
}

local function is_seed(c)
    return c and SMODS.has_enhancement(c, "m_poke_seed")
end

local function is_flower(c)
    return c and SMODS.has_enhancement(c, "m_poke_flower")
end

local function same_type_count(c)
    local ptype = pokermon.get_type(c) or "Grass"
    return #pokermon.find_pokemon_type(ptype)
end

local function just_bloomed(c)
    if is_flower(c) then return true end
    local e = c and c.ability and type(c.ability.extra) == "table" and c.ability.extra
    if e and e.level then
        local seed_center = G.P_CENTERS.m_poke_seed
        local cap = e.level_max
            or (seed_center and seed_center.config and seed_center.config.extra and seed_center.config.extra.level_max)
            or 5
        if e.level >= cap then return true end
    end
    return false
end

local function growth_add(self, card, from_debuff)
    pokermon.change_growth_level(card.ability.extra.growth or 0)
end

local function growth_remove(self, card, from_debuff)
    pokermon.change_growth_level(-(card.ability.extra.growth or 0))
end

local function drop_growth_on_evo(self, card, context, current)
    if context.evolution and not context.blueprint and not card.gone
        and not next(SMODS.find_card("j_poke_everstone"))
        and current >= self.config.evo_rqmt
        and G.P_CENTERS["j_lovely_meowscarada"]
        and not card.ability.extra.lovely_growth_dropped then
        pokermon.change_growth_level(-(card.ability.extra.growth or 0))
        card.ability.extra.lovely_growth_dropped = true
    end
end

local sprigatito = {
    name = "sprigatito",
    designer = "Licaiwei&Hans",
    config = { extra = { growth = 1, seeds_scored = 0 }, evo_rqmt = 8 },
    loc_vars = function(self, info_queue, center)
        info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
        info_queue[#info_queue + 1] = { set = "Other", key = "growth_level" }
        return { vars = {
            center.ability.extra.growth,
            math.max(0, self.config.evo_rqmt - center.ability.extra.seeds_scored),
        } }
    end,
    rarity = 2,
    cost = 4,
    gen = 9,
    stage = "Basic",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        if context.pre_discard and context.full_hand and not context.hook
            and not context.blueprint then
            local targets = {}
            for _, c in pairs(context.full_hand) do
                if c and c.config.center == G.P_CENTERS.c_base then
                    targets[#targets + 1] = c
                end
            end
            if #targets > 0 then
                local target = pseudorandom_element(targets, pseudoseed("lovely_sprigatito"))
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = localize("lovely_meowha_ex"),
                    colour = G.C.MULT,
                })
                G.E_MANAGER:add_event(Event({
                    trigger = 'after',
                    delay = 0.25,
                    func = function()
                        if target and not target.gone then
                            pokermon.convert_cards({ target }, { mod_conv = "m_poke_seed" }, true, true)
                        end
                        return true
                    end
                }))
            end
        end

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            card.lovely_seed_watch = {}
            for _, c in ipairs(context.scoring_hand or {}) do
                if is_seed(c) then card.lovely_seed_watch[c] = true end
            end
        end

        if context.individual and context.cardarea == G.play and not context.blueprint
            and not context.other_card.debuff and card.lovely_seed_watch
            and card.lovely_seed_watch[context.other_card] then
            card.lovely_seed_watch[context.other_card] = nil
            card.ability.extra.seeds_scored = card.ability.extra.seeds_scored + 1
        end

        if context.after and context.cardarea == G.jokers then
            card.lovely_seed_watch = nil
        end

        return pokermon.scaling_evo(self, card, context, "j_lovely_floragato",
            card.ability.extra.seeds_scored, self.config.evo_rqmt)
    end,
    add_to_deck = growth_add,
    remove_from_deck = growth_remove,
    attributes = { "enhancements", "modify_card", "discard", "condition_evo" },
}

local floragato = {
    name = "floragato",
    designer = "Licaiwei&Hans",
    config = { extra = { growth = 1, flowers_bloomed = 0 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, center)
        info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
        info_queue[#info_queue + 1] = { set = "Other", key = "growth_level" }
        return { vars = {
            center.ability.extra.growth,
            math.max(0, self.config.evo_rqmt - center.ability.extra.flowers_bloomed),
        } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 9,
    stage = "One",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            card.lovely_flower_watch = {}
            for _, c in ipairs(context.scoring_hand or {}) do
                if is_seed(c) then
                    card.lovely_flower_watch[#card.lovely_flower_watch + 1] = c
                end
            end
        end

        if context.repetition and not context.end_of_round and context.cardarea == G.play
            and G.GAME.current_round.hands_played == 0 and is_seed(context.other_card) then
            return {
                message = localize("k_again_ex"),
                repetitions = 1,
                card = card,
            }
        end

        if context.after and context.cardarea == G.jokers and not context.blueprint then
            for _, c in ipairs(card.lovely_flower_watch or {}) do
                if just_bloomed(c) then
                    card.ability.extra.flowers_bloomed = card.ability.extra.flowers_bloomed + 1
                end
            end
            card.lovely_flower_watch = nil
        end

        drop_growth_on_evo(self, card, context, card.ability.extra.flowers_bloomed)

        return pokermon.scaling_evo(self, card, context, "j_lovely_meowscarada",
            card.ability.extra.flowers_bloomed, self.config.evo_rqmt)
    end,
    add_to_deck = growth_add,
    remove_from_deck = growth_remove,
    attributes = { "enhancements", "retrigger", "condition_evo" },
}

local meowscarada = {
    name = "meowscarada",
    designer = "Licaiwei&Hans",
    config = { extra = { growth = 0 } },
    loc_vars = function(self, info_queue, center)
        info_queue[#info_queue + 1] = { set = "Other", key = "lovely_protean" }
        info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
        return { vars = { same_type_count(center) } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 9,
    stage = "Two",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers then
            card.lovely_meow_shouted = false
            if not context.blueprint then
                local bloom = false
                for _, c in ipairs(context.scoring_hand or {}) do
                    if is_seed(c) or is_flower(c) then bloom = true break end
                end
                if bloom then
                    card.lovely_meow_shouted = true
                    card_eval_status_text(card, 'extra', nil, nil, nil,
                        { message = localize("lovely_thousand_blooms_ex"), colour = G.C.MULT })
                end
                if G.GAME.current_round.hands_played == 0 then
                    local first = (context.scoring_hand or {})[1]
                    local new_type = first and first.base and suit_types[first.base.suit]
                    if new_type and pokermon.get_type(card) ~= new_type then
                        pokermon.apply_type_sticker(card, new_type)
                    end
                end
            end
        end

        if context.repetition and not context.end_of_round and context.cardarea == G.play
            and (is_seed(context.other_card) or is_flower(context.other_card)) then
            return {
                repetitions = same_type_count(card),
                card = card,
            }
        end
    end,
    add_to_deck = growth_add,
    remove_from_deck = growth_remove,
    attributes = { "enhancements", "retrigger", "types", "joker" },
}

return {
    name = "Sprigatito Family",
    enabled = true,
    list = { sprigatito, floragato, meowscarada },
}
