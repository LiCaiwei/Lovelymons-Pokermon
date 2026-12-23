local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function add_discard(n)
    G.GAME.round_resets.discards = G.GAME.round_resets.discards + n
    ease_discard(n)
end

local function grow_discard(self, card, from_debuff)
    add_discard(self.config.extra and self.config.extra.d_size or 1)
end

local function shrink_discard(self, card, from_debuff)
    add_discard(-(self.config.extra and self.config.extra.d_size or 1))
end

local function same_suit_play()
    local cards = G.play and G.play.cards
    if not cards or #cards < 2 then return false end
    local s = cards[1] and cards[1].base and cards[1].base.suit
    if not s then return false end
    for i = 2, #cards do
        local c = cards[i]
        if not (c and c.base and c.base.suit == s) then return false end
    end
    return true
end

local suit_types = {Hearts="Fire", Diamonds="Earth", Clubs="Grass", Spades="Dark"}
local function flush(ctx)
    return ctx.scoring_name == "Flush" or (ctx.poker_hands and next(ctx.poker_hands.Flush or {}) ~= nil)
end

local bond_suits = {"Hearts", "Diamonds", "Clubs", "Spades"}
local bond_keep = {"lovely_froakie_id", "lovely_bond_suits"}

local function raised(card)
    return card.sort_id and card.ability.extra.lovely_froakie_id == card.sort_id
end

local function migrate_froakie(e)
    if (e.mult_v or 1) < 2 then
        e.mult = math.max(0, (e.mult or 4) - 1)
        e.mult_v = 2
    end
end

local function complete(e)
    return #(e.lovely_bond_suits or "") == 4
end

local function bond_notice(key)
    G.E_MANAGER:add_event(Event({
        trigger = 'after', delay = 0.35, blocking = false,
        func = function()
            attention_text({text = localize(key), major = G.play or G.ROOM or G.ROOM_ATTACH, align = 'cm',
                offset = {x = 0, y = -2.7}, scale = 0.72, colour = G.C.WHITE,
                hold = 2 * (G.SETTINGS.GAMESPEED or 1)})
            return true
        end
    }))
end

-- Honour the actual Flush subset (Four Fingers, wild cards, etc.).
local function record_flush(card, ctx, basic)
    if not ctx.before or ctx.cardarea ~= G.jokers or ctx.blueprint or ctx.retrigger_joker
        or not flush(ctx) or not card.sort_id then return end
    local e = card.ability.extra
    if basic and not raised(card) then
        e.lovely_froakie_id, e.lovely_bond_suits = card.sort_id, ""
    end
    if not raised(card) or complete(e) then return end
    local group = ctx.poker_hands and ctx.poker_hands.Flush
    local cards = (group and group[1]) or ctx.scoring_hand
    if not (cards and cards[1]) then return end
    local preferred = cards[1].base.suit
    local index
    for i, suit in ipairs(bond_suits) do
        local matches = true
        for _, c in ipairs(cards) do
            if not c:is_suit(suit, nil, true) then matches = false break end
        end
        if matches then
            index = index or i
            if suit == preferred then index = i break end
        end
    end
    local seen = e.lovely_bond_suits or ""
    if not index or seen:find(tostring(index), 1, true) then return end
    e.lovely_bond_suits = seen .. index
    local suit = bond_suits[index]
    card_eval_status_text(card, 'extra', nil, nil, nil, {
        message = localize("lovely_bond_" .. suit), colour = G.C.SUITS[suit]
    })
    if complete(e) then bond_notice("lovely_bond_complete") end
    return true
end

local function leftmost_played()
    return G.play and G.play.cards and G.play.cards[1] or nil
end

local function lead_match(ctx)
    local first = leftmost_played()
    if not (first and first ~= ctx.other_card and first.base and first.base.suit) then return false end
    return ctx.other_card:is_suit(first.base.suit)
end

local function showdown_boss()
    local blind = G.GAME and G.GAME.blind
    local center = blind and blind.config and blind.config.blind
    return center and center.boss and center.boss.showdown == true
end

local protean_moves = {
    Water = { key = "lovely_water_shuriken", text = "飞水手里剑！" },
    Grass = { key = "lovely_protean_grass", text = "急速折返！" },
    Dark = { key = "lovely_protean_dark", text = "恶之波动！" },
    Earth = { key = "lovely_protean_earth", text = "撒菱！" },
}

local function reset_protean_type(card)
    local base = card.config and card.config.center and card.config.center.ptype
    if not base then return end
    local changed = false
    for _, t in ipairs(POKE_TYPES or {}) do
        local k = string.lower(t) .. "_sticker"
        if card.ability[k] then
            card.ability[k] = false
            changed = true
        end
    end
    if type(card.ability.extra) == "table" and card.ability.extra.ptype then
        card.ability.extra.ptype = base
    end
    if changed and card.area == G.jokers and G.GAME and G.GAME.blind then
        SMODS.recalc_debuff(card)
    end
end

local function protean(card, ctx, spoke)
    if ctx.end_of_round and ctx.cardarea == G.jokers and not ctx.blueprint
        and not ctx.individual and not ctx.repetition and ctx.main_eval then
        reset_protean_type(card)
    end
    if ctx.before and ctx.cardarea == G.jokers and not ctx.blueprint
        and G.GAME.current_round.hands_played == 0 then
        local first = ctx.scoring_hand and ctx.scoring_hand[1]
        local suit = first and first.base and first.base.suit
        local new_type = suit and suit_types[suit]
        if new_type and pokermon.get_type(card) ~= new_type then
            pokermon.apply_type_sticker(card, new_type)
        end
        local cur = pokermon.get_type(card)
        local move = cur and protean_moves[cur]
        if move and not spoke then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = shout_text(move.key, move.text), colour = G.C.BLUE })
        end
    end
    if ctx.individual and ctx.cardarea == G.play and ctx.other_card and ctx.other_card.base then
        if ctx.other_card == ((ctx.scoring_hand and ctx.scoring_hand[1]) or leftmost_played()) then return end
        local t = pokermon.get_type(card)
        if t and suit_types[ctx.other_card.base.suit] == t then
            return #pokermon.find_pokemon_type(t)
        end
    end
end

-- Transformation follows the normal line. Battle Bond remains a separate event.
table.insert(POKE_EVO_OVERRIDES, {"froakie", "frogadier", "greninja"})

local froakie = {
    name = "froakie",
    poke_custom_values_to_keep = bond_keep,
    designer = "Licaiwei",
    config = { extra = { d_size = 1, mult = 3, triggers = 0, mult_v = 2 }, evo_rqmt = 30 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        migrate_froakie(e)
        return { vars = { e.d_size, e.mult, e.triggers or 0, self.config.evo_rqmt } }
    end,
    rarity = 2,
    cost = 4,
    gen = 6,
    stage = "Basic",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        migrate_froakie(e)
        if context.individual and context.cardarea == G.play and lead_match(context) then
            if not context.blueprint then e.triggers = (e.triggers or 0) + 1 end
            return {mult=e.mult}
        end
        record_flush(card, context, true)
        if context.evolution and not context.blueprint and not raised(card) then
            e.lovely_froakie_id, e.lovely_bond_suits = card.sort_id, ""
        end
        return pokermon.scaling_evo(self, card, context, "j_lovely_frogadier",
            e.triggers or 0, self.config.evo_rqmt)
    end,
    add_to_deck = function(self, card, from_debuff)
        local e = card.ability.extra
        migrate_froakie(e)
        if not from_debuff and not raised(card) then
            card.ability.extra.lovely_froakie_id = card.sort_id
            card.ability.extra.lovely_bond_suits = ""
        end
        grow_discard(self, card, from_debuff)
    end,
    remove_from_deck = shrink_discard,
    attributes = { "discards", "mult", "hand_type", "scaling_evo" },
}

local frogadier = {
    name = "frogadier",
    poke_custom_values_to_keep = bond_keep,
    designer = "Licaiwei",
    config = { extra = { d_size = 1, mult = 4, chips = 30, flushes = 0 }, evo_rqmt = 10 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.d_size, e.mult, e.chips, e.flushes or 0, self.config.evo_rqmt } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 6,
    stage = "One",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.individual and context.cardarea == G.play and lead_match(context) then
            return {mult=e.mult, chips=e.chips}
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint
            and not context.retrigger_joker and flush(context) then
            record_flush(card, context)
            e.flushes = (e.flushes or 0) + 1
        end
        return pokermon.scaling_evo(self, card, context, "j_lovely_greninja",
            e.flushes or 0, self.config.evo_rqmt)
    end,
    add_to_deck = grow_discard,
    remove_from_deck = shrink_discard,
    attributes = { "discards", "mult", "chips", "hand_type", "scaling_evo" },
}

local greninja = {
    name = "greninja",
    poke_custom_values_to_keep = bond_keep,
    designer = "Licaiwei",
    config = { extra = { d_size = 1, mult = 4, chips = 30 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        if info_queue then info_queue[#info_queue+1] = {set="Other",key="lovely_protean"} end
        local result = {vars={e.d_size,e.mult,e.chips}}
        if raised(card) then
            local ready = complete(e)
            if not ready then result.key = "j_lovely_greninja_training" end
            if info_queue then
                local marks = {}
                for i = 1, 4 do
                    marks[i] = (e.lovely_bond_suits or ""):find(tostring(i), 1, true) and "✓" or "？"
                end
                info_queue[#info_queue+1] = {set="Other", vars=marks,
                    key=ready and "lovely_bond_ready" or "lovely_bond_progress"}
            end
        end
        return result
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 6,
    stage = "Two",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    megas = { "mega_greninja" },
    calculate = function(self, card, context)
        local e = card.ability.extra
        local n = protean(card, context, record_flush(card, context))
        if n then return {chips=e.chips*(1+n), mult=e.mult*(1+n)} end
        if context.blueprint or not card.sort_id or e.lovely_froakie_id ~= card.sort_id then return end
        if context.before and context.cardarea == G.jokers then
            e.lovely_flush_round = flush(context) and G.GAME.round or nil
            e.lovely_bond_ready = nil
        elseif context.end_of_round and context.main_eval and not context.individual and not context.repetition then
            e.lovely_bond_ready = complete(e) and context.beat_boss and context.game_over == false and showdown_boss()
                and G.GAME.current_round.hands_played == 1
                and e.lovely_flush_round ~= nil and e.lovely_flush_round == G.GAME.round
        elseif context.evolution and e.lovely_bond_ready and complete(e) then
            e.lovely_bond_ready = nil
            local key = "j_lovely_greninja_ash"
            if pokermon.can_evolve(self, card, context, key) then
                pokermon.do_evolution_anim(card, function()
                    pokermon.evolve(card, key, true)
                    if card.config.center.key == key then bond_notice("lovely_bond_transform") end
                end)
            end
        end
    end,
    add_to_deck = grow_discard,
    remove_from_deck = shrink_discard,
    attributes = { "discards", "mult", "chips", "suit" },
}

local mega_greninja = {
    name = "mega_greninja",
    poke_custom_values_to_keep = bond_keep,
    designer = "Licaiwei",
    config = { extra = { d_size = 1, x_same = 1.3, x_per_same = 0.1 } },
    loc_vars = function(self, info_queue, card)
        if info_queue then info_queue[#info_queue+1] = {set="Other",key="lovely_protean"} end
        local e = card.ability.extra
        return {vars={e.d_size, e.x_same or 1.3, e.x_per_same or 0.1}}
    end,
    rarity = "poke_mega",
    cost = 12,
    gen = 6,
    stage = "Mega",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_water_shuriken"), colour = G.C.BLUE })
        end
        local n = protean(card, context)
        if n then
            local e = card.ability.extra
            return {x_mult=(e.x_same or 1.3)+(e.x_per_same or 0.1)*n}
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        add_discard(1)
    end,
    remove_from_deck = function(self, card, from_debuff)
        add_discard(-1)
    end,
    attributes = { "discards", "xmult", "suit" },
}

local greninja_ash = {
    name = "greninja_ash",
    designer = "Licaiwei",
    artist = "Licaiwei",
    atlas = "jokers",
    -- Use the registered Shiny suffix only, skip the second shiny_ prefix lookup.
    poke_no_custom_atlas = true,
    pos = { x = 3, y = 0 },
    soul_pos = { x = 4, y = 0 },
    config = { extra = { x_same = 1.2, x_flush = 1.5, escale = 0.25 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.x_same, e.x_flush } }
    end,
    rarity = "lovely_bond",
    cost = 20,
    gen = 6,
    stage = "Legendary",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    in_pool = function(self, args) return false end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers and context.scoring_name and not context.blueprint then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_golden_shuriken"), colour = G.C.BLUE })
        end
        if context.individual and context.cardarea == G.play and context.other_card then
            local first = leftmost_played()
            local suit = first and first.base and first.base.suit
            if suit and context.other_card ~= first and context.other_card:is_suit(suit) then
                return { x_mult = same_suit_play() and e.x_flush or e.x_same }
            end
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        G.GAME.round_resets.hands = G.GAME.round_resets.hands + 1
        G.GAME.round_resets.hands_max = (G.GAME.round_resets.hands_max or G.GAME.round_resets.hands) + 1
        ease_hands_played(-1)
        add_discard(1)
    end,
    remove_from_deck = function(self, card, from_debuff)
        G.GAME.round_resets.hands = G.GAME.round_resets.hands - 1
        ease_hands_played(1)
        add_discard(-1)
    end,
    attributes = { "discards", "hands", "xmult", "suit" },
}

return {
    name = "Froakie Line",
    enabled = true,
    list = { froakie, frogadier, greninja, mega_greninja, greninja_ash },
}
