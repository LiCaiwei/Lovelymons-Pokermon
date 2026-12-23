local function species(j)
    local c = j and j.config and j.config.center
    if c and (c.stage or c.ptype) and not j.gone and not j.getting_sliced and not j.removed then
        return c.name or c.key
    end
end

local function negative_count(exclude)
    local n = 0
    for _, j in ipairs(G.jokers and G.jokers.cards or {}) do
        if j ~= exclude and species(j) and j.edition and j.edition.negative then
            n = n + 1
        end
    end
    return n
end

local function progress(e)
    -- Legacy saves used thresholds 2,3,4... instead of 1,3,5...
    if e.rqmt_inc ~= 2 then
        e.rqmt = 1 + 2 * math.max(0, (e.rqmt or 2) - 2)
        e.rqmt_inc = 2
    end
    return math.max(0, e.rqmt - (e.bosses or 0))
end

local function negative_info(info_queue, card)
    if G.P_CENTERS and G.P_CENTERS.e_negative
        and not (card and card.edition and card.edition.negative) then
        info_queue[#info_queue + 1] = G.P_CENTERS.e_negative
    end
end

local function migrate_legacy_negative_slot(card)
    if card.ability and card.ability.lovely_negative then
        card.ability.lovely_negative = nil
        if G.jokers and G.jokers.config then
            G.jokers.config.card_limit = math.max(0, G.jokers.config.card_limit - 1)
        end
    end
end

local function ensure_negative(self, card)
    migrate_legacy_negative_slot(card)
    if card.set_edition and not (card.edition and card.edition.negative) then
        card:set_edition("e_negative", true, true)
    end
end

local function remove_legacy_negative_slot(self, card)
    if card.ability and card.ability.lovely_negative then
        card.ability.lovely_negative = nil
        if G.jokers and G.jokers.config then
            G.jokers.config.card_limit = math.max(0, G.jokers.config.card_limit - 1)
        end
    end
end

local giratina = {
    name = "giratina",
    designer = "Licaiwei",
    config = { extra = { bosses = 0, rqmt = 1, rqmt_inc = 2 } },
    loc_vars = function(self, info_queue, card)
        negative_info(info_queue, card)
        local e = card.ability.extra
        return { vars = { progress(e), e.rqmt, e.rqmt_inc } }
    end,
    rarity = 4,
    cost = 20,
    gen = 4,
    stage = "Legendary",
    ptype = "Psychic",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    add_to_deck = ensure_negative,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.end_of_round and context.game_over == false and context.main_eval
            and context.beat_boss and not context.blueprint and not card.debuff then
            if context.retrigger_joker then return end
            if progress(e) > 0 then e.bosses = (e.bosses or 0) + 1 end
            if progress(e) > 0 then return end
            G.GAME.lovely_giratina_copied = G.GAME.lovely_giratina_copied or {}
            local seen = G.GAME.lovely_giratina_copied
            for i = #G.jokers.cards, 1, -1 do
                local target = G.jokers.cards[i]
                local name = species(target)
                if target ~= card and name and not seen[name] then
                    local clone = copy_card(target, nil, nil, nil, true)
                    clone:set_edition("e_negative", true, true)
                    clone:add_to_deck()
                    G.jokers:emplace(clone)
                    seen[name] = true
                    e.bosses = 0
                    e.rqmt = e.rqmt + e.rqmt_inc
                    target:juice_up(0.6, 0.6)
                    card_eval_status_text(card, "extra", nil, nil, nil,
                        { message = localize("lovely_shadow_force"), colour = G.C.DARK_EDITION })
                end
            end
        end
    end,
}

local giratina_origin = {
    name = "giratina_origin",
    designer = "Licaiwei",
    config = { extra = {} },
    loc_vars = function(self, info_queue, card)
        negative_info(info_queue, card)
        return { vars = { negative_count() } }
    end,
    rarity = 4,
    cost = 30,
    gen = 4,
    stage = "Legendary",
    ptype = "Psychic",
    blueprint_compat = false,
    perishable_compat = true,
    eternal_compat = true,
    add_to_deck = ensure_negative,
    remove_from_deck = remove_legacy_negative_slot,
    in_pool = function(self)
        return false
    end,
    calculate = function(self, card, context)
        if not context.retrigger_joker_check or context.blueprint or card.debuff then return end
        local ctx = context.other_context
        if not ctx or ctx.retrigger_joker or ctx.end_of_round or ctx.repetition then return end
        if not (ctx.joker_main or ctx.individual or ctx.other_joker) then return end
        if context.other_card == card or not species(context.other_card) then return end
        local n = negative_count(card)
        if n > 0 then return { repetitions = n } end
    end,
}

local GIRATINA_SPAWN_KEYS = {
    j_lovely_giratina = true,
    j_lovely_giratina_origin = true,
}

if SMODS.create_card and not _G.__lovely_giratina_negative_smods then
    _G.__lovely_giratina_negative_smods = true
    local smods_create_card = SMODS.create_card
    SMODS.create_card = function(t)
        t = t or {}
        if GIRATINA_SPAWN_KEYS[t.key] then
            t.edition = "e_negative"
        end
        return smods_create_card(t)
    end
end

if create_card and not _G.__lovely_giratina_negative_global then
    _G.__lovely_giratina_negative_global = true
    local global_create_card = create_card
    create_card = function(...)
        local created = global_create_card(...)
        if created and created.config and GIRATINA_SPAWN_KEYS[created.config.center_key]
            and not (created.edition and created.edition.negative) and created.set_edition then
            created:set_edition("e_negative", true, true)
        end
        return created
    end
end

return {
    name = "Giratina Line",
    enabled = true,
    list = { giratina, giratina_origin },
}
