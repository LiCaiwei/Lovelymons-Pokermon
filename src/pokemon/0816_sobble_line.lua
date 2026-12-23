local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local BASE_CHANCE = 15
local has_gmax = (SMODS.Rarities and SMODS.Rarities["agar_gmax"]) and true or false

local function current_fails(e)
    return e.fails or 0
end

local function own_probability(card, context, e, denominator, options)
    if context.mod_probability and not context.blueprint then
        local numerator = context.numerator + (e.plus_odds or 0)
        if e.own_roll then
            if options.double_fails then
                numerator = numerator * (2 ^ current_fails(e))
            elseif options.pity then
                numerator = numerator + current_fails(e)
            end
        end
        return {
            numerator = math.min(context.denominator or denominator, numerator),
        }
    end
end

local function roll_scoring_card(card, context, denominator, options)
    if not (context.individual and context.cardarea == G.play and context.other_card and not context.other_card.debuff) then
        return nil
    end

    local e = card.ability.extra
    e.roll_index = (e.roll_index or 0) + 1
    e.own_roll = true
    local seed = "lovely_sobble_" .. tostring(card.sort_id or card.unique_val or 0)
        .. "_" .. tostring(G.GAME.round or 0) .. "_" .. tostring(e.roll_index)
    local success = SMODS.pseudorandom_probability(card, seed, 1, denominator, "lovely_sobble")
    e.own_roll = false

    if options.track_fails and not context.blueprint then
        if success then
            e.fails = 0
        else
            e.fails = current_fails(e) + 1
        end
    end

    if not success then return nil end

    local result = {}
    if options.mult then result.mult = options.mult end
    if options.xmult then result.xmult = options.xmult end
    if next(result) == nil then return nil end
    if options.callout and not context.blueprint and not card.lovely_callout_shouted then
        card.lovely_callout_shouted = true
        card_eval_status_text(card, "extra", nil, nil, nil, {
            message = options.callout,
            colour = options.colour or G.C.MULT,
        })
    end
    return result
end

local function reset_callout(card, context)
    if context.before and context.cardarea == G.jokers then
        card.lovely_callout_shouted = false
    end
end

local function fallback_chance(e, options)
    local numerator = 1 + (e.plus_odds or 0)
    if options.double_fails then
        numerator = numerator * (2 ^ current_fails(e))
    elseif options.pity then
        numerator = numerator + current_fails(e)
    end
    return numerator, e.chance or BASE_CHANCE
end

local function display_chance(card, options)
    local e = card.ability.extra
    local denominator = e.chance or BASE_CHANCE
    local numerator
    if SMODS and SMODS.get_probability_vars and G.jokers then
        e.own_roll = true
        local ok, modified_numerator, modified_denominator = pcall(
            SMODS.get_probability_vars,
            card,
            1,
            denominator,
            "lovely_sobble"
        )
        e.own_roll = nil
        if ok then
            numerator = modified_numerator
            denominator = modified_denominator or denominator
        else
            numerator, denominator = fallback_chance(e, options)
        end
    else
        numerator, denominator = fallback_chance(e, options)
    end
    return math.min(denominator, numerator), denominator
end

local function load_chance(self, card)
    if card.ability and card.ability.extra then
        local e = card.ability.extra
        e.chance = BASE_CHANCE
        e.own_roll = nil
        if self.config.extra.fails == nil then e.fails = nil end
    end
end

local sobble = {
    name = "sobble",
    designer = "Licaiwei",
    config = {extra = {plus_odds = 1, chance = BASE_CHANCE, mult = 20, rounds = 5}},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        local numerator, denominator = display_chance(card, {})
        return {vars = {e.plus_odds, denominator, e.mult, e.rounds or 5, numerator}}
    end,
    rarity = 2,
    cost = 5,
    gen = 8,
    stage = "Basic",
    ptype = "Water",
    starter = true,
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        reset_callout(card, context)
        local probability = own_probability(card, context, card.ability.extra, card.ability.extra.chance, {})
        if probability then return probability end

        local result = roll_scoring_card(card, context, card.ability.extra.chance, {
            mult = card.ability.extra.mult,
            callout = shout_text("lovely_snipe_ex", "狙击！"),
        })
        if result then return result end

        return pokermon.level_evo(self, card, context, "j_lovely_drizzile")
    end,
    attributes = {"mod_chance", "mult", "round_evo"},
    load = load_chance,
}

local drizzile = {
    name = "drizzile",
    designer = "Licaiwei",
    config = {extra = {plus_odds = 1, chance = BASE_CHANCE, mult = 20, fails = 0, rounds = 5}},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        local numerator, denominator = display_chance(card, {pity = true})
        return {vars = {e.plus_odds, denominator, e.mult, e.rounds or 5, numerator}}
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 8,
    stage = "One",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        reset_callout(card, context)
        local probability = own_probability(card, context, card.ability.extra, card.ability.extra.chance, {pity = true})
        if probability then return probability end

        local result = roll_scoring_card(card, context, card.ability.extra.chance, {
            track_fails = true,
            mult = card.ability.extra.mult,
            callout = shout_text("lovely_snipe_ex", "狙击！"),
        })
        if result then return result end

        return pokermon.level_evo(self, card, context, "j_lovely_inteleon")
    end,
    attributes = {"mod_chance", "mult", "round_evo"},
    load = load_chance,
}

local inteleon = {
    name = "inteleon",
    designer = "Licaiwei",
    config = {extra = {plus_odds = 1, chance = BASE_CHANCE, mult = 20, xmult = 1.5, fails = 0}},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        local numerator, denominator = display_chance(card, {pity = true})
        return {vars = {e.plus_odds, denominator, e.mult, e.xmult, numerator}}
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 8,
    stage = "Two",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    gmax = has_gmax and "gmax_inteleon" or nil,
    calculate = function(self, card, context)
        reset_callout(card, context)
        local probability = own_probability(card, context, card.ability.extra, card.ability.extra.chance, {pity = true})
        if probability then return probability end

        return roll_scoring_card(card, context, card.ability.extra.chance, {
            track_fails = true,
            mult = card.ability.extra.mult,
            xmult = card.ability.extra.xmult,
            callout = shout_text("lovely_snipe_ex", "狙击！"),
        })
    end,
    attributes = {"mod_chance", "mult", "xmult"},
    load = load_chance,
}

local gmax_inteleon = {
    name = "gmax_inteleon",
    dependencies = { "Agarmons" },
    atlas = "jokers",
    poke_no_custom_atlas = true,
    pos = { x = 12, y = 0 },
    soul_pos = { x = 13, y = 0 },
    artist = "Hao",
    config = {extra = {plus_odds = 2, chance = BASE_CHANCE, xmult = 5, fails = 0}},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        local numerator, denominator = display_chance(card, {double_fails = true})
        return {vars = {e.plus_odds, denominator, e.xmult, numerator}}
    end,
    rarity = "agar_gmax",
    cost = 12,
    gen = 8,
    stage = "Gigantamax",
    ptype = "Water",
    display_size = {w = 71 * 1.2, h = 95 * 1.2},
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    in_pool = function(self) return false end,
    calculate = function(self, card, context)
        reset_callout(card, context)
        local probability = own_probability(card, context, card.ability.extra, card.ability.extra.chance, {double_fails = true})
        if probability then return probability end

        return roll_scoring_card(card, context, card.ability.extra.chance, {
            track_fails = true,
            xmult = card.ability.extra.xmult,
            callout = shout_text("lovely_gmax_inteleon_call", "超极巨狙击神射！"),
            colour = G.C.RARITY and G.C.RARITY.agar_gmax or G.C.RED,
        })
    end,
    load = load_chance,
    lovely_own_callout = true,
    attributes = {"mod_chance", "xmult"},
}

local list = {sobble, drizzile, inteleon}
if has_gmax then list[#list + 1] = gmax_inteleon end
return {
    name = "Sobble Family",
    enabled = true,
    list = list,
}
