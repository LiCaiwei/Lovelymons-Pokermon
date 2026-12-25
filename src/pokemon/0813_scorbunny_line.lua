local suit_types = {
    Hearts = "Fire",
    Diamonds = "Earth",
    Clubs = "Grass",
    Spades = "Dark",
}

local has_gmax = (SMODS.Rarities and SMODS.Rarities["agar_gmax"]) and true or false

local type_lines = {
    Fire = "lovely_cinderace_fire_ex",
    Earth = "lovely_cinderace_earth_ex",
    Grass = "lovely_cinderace_grass_ex",
    Dark = "lovely_cinderace_dark_ex",
}

local gmax_lines = {
    Fire = "lovely_gmax_cinderace_fire_ex",
    Earth = "lovely_gmax_cinderace_earth_ex",
    Grass = "lovely_gmax_cinderace_grass_ex",
    Dark = "lovely_gmax_cinderace_dark_ex",
}

local function shout(card, context, lines)
    if not context.before or context.cardarea ~= G.jokers or context.blueprint then return end
    local ptype = pokermon.get_type(card)
    local key = ptype and lines[ptype]
    if not key then return end
    card_eval_status_text(card, "extra", nil, nil, nil, {
        message = localize(key),
        colour = (G.C and G.C["poke_" .. ptype:lower()]) or G.C.MULT,
    })
end

local function is_first_hand()
    return G.GAME and G.GAME.current_round and G.GAME.current_round.hands_played == 0
end

local GMAX_HANDS = 3
local GMAX_KEY = "j_lovely_gmax_cinderace"
local GMAX_BASE = "j_lovely_cinderace"

local function gmax_turns_left(card)
    return math.max(GMAX_HANDS - (card.ability.extra.kick_plays or 0), 1)
end

local function sync_gmax_turns(card)
    card.ability.gmax_turns_left = gmax_turns_left(card)
end

local function guard_gmax(card)
    if not (AG and AG.gmax and AG.gmax.end_turn) then return end
    if AG.gmax.lovely_guard then return end
    AG.gmax.lovely_guard = true
    local old_end = AG.gmax.end_turn
    AG.gmax.end_turn = function(c)
        if c and c.config and c.config.center and c.config.center.key == GMAX_KEY then
            c.ability.gmax_turns_left = gmax_turns_left(c)
            return
        end
        return old_end(c)
    end
    local old_devolve = AG.gmax.devolve
    if old_devolve then
        AG.gmax.devolve = function(c)
            if c and c.config and c.config.center and c.config.center.key == GMAX_KEY then
                c.ability.gmax_turns_left = gmax_turns_left(c)
                return
            end
            return old_devolve(c)
        end
    end
end

local function update_gmax(card, context)
    guard_gmax(card)
    if context.setting_blind or context.joker_main then sync_gmax_turns(card) end
    if not context.after or context.retrigger_joker then return end
    card.ability.extra.kick_plays = (card.ability.extra.kick_plays or 0) + 1
    if card.ability.extra.kick_plays < GMAX_HANDS then
        sync_gmax_turns(card)
        return
    end
    card.ability.extra.kick_plays = 0
    local function revert() pokermon.evolve(card, GMAX_BASE, true) end
    if AG and AG.defer then AG.defer(revert) else revert() end
end

local function reset_round(card)
    local e = card.ability.extra
    e.kick_right, e.kick_hits, e.kick_gain, e.kick_scored = false, 0, 0, nil
    if e.kick_old_type then
        if e.kick_old_sticker then
            pokermon.apply_type_sticker(card, e.kick_old_sticker)
        else
            for _, t in ipairs(POKE_TYPES or {}) do
                card.ability[t:lower() .. "_sticker"] = false
            end
            e.ptype = e.kick_old_type
            if card.area == G.jokers and G.GAME and G.GAME.blind then SMODS.recalc_debuff(card) end
        end
        e.kick_old_type, e.kick_old_sticker = nil, nil
    end
end

local function protean(card, first)
    local e = card.ability.extra
    local t = first and first.base and suit_types[first.base.suit]
    if t and t ~= pokermon.get_type(card) then
        e.kick_old_type = pokermon.get_type(card) or "Fire"
        e.kick_old_sticker = pokermon.type_sticker_applied(card)
        pokermon.apply_type_sticker(card, t)
    end
end

-- Choose from cards that really belong to the scoring set, in play order.
-- Steamodded passes the original poker-hand set during modify_scoring_hand
-- and the filtered set during individual scoring.
local function scoring_edge(e, ctx)
    local scoring = ctx.scoring_hand
    if not scoring then return nil end
    local hand = ctx.full_hand or scoring
    local included = {}
    for _, candidate in ipairs(scoring) do included[candidate] = true end
    local splash = ctx.modify_scoring_hand and next(find_joker("Splash"))
    local first, last, step = 1, #hand, 1
    if e.kick_right then first, last, step = #hand, 1, -1 end
    for i = first, last, step do
        local candidate = hand[i]
        local eligible = included[candidate]
        if ctx.modify_scoring_hand then
            -- Match Steamodded's native eligibility, including Stone/Splash.
            eligible = (eligible or splash or SMODS.always_scores(candidate))
                and not SMODS.never_scores(candidate)
        end
        if eligible then return candidate end
    end
end

-- Restore only the limits actually deducted by the previous version.
local function load_old(self, card, saved)
    local e = saved.ability and saved.ability.extra
    if type(e) ~= "table" or e.kick_step ~= nil then return end
    local gmax = e.x_per ~= nil
    if not gmax and e.bonus == nil then return end
    if saved.added_to_deck and not saved.debuff then
        local params = G.GAME.starting_params
        params.play_limit = params.play_limit + (gmax and 4 or 1)
        if not gmax then params.discard_limit = params.discard_limit + 1 end
        if G.hand then SMODS.change_play_limit(0) end
        SMODS.update_hand_limit_text(true, true)
    end
    e.triggers, e.bonus, e.x_per = nil, nil, nil
    for k, v in pairs(self.config.extra) do e[k] = v end
end

local function family(name, stage, cost, base, step, rounds, evolution)
    local gmax = name == "gmax_cinderace"
    local changes_type = stage == "Two" or gmax
    local extra = {
        mult = base, rounds = rounds, escale = 0.25,
        kick_step = step, kick_gain = 0, kick_hits = 0, kick_right = false,
    }
    local function loc_vars(self, queue, card)
        if changes_type then queue[#queue + 1] = { set = "Other", key = "lovely_protean" } end
        local e = card.ability.extra
        return { vars = {
            e.mult or 1, localize(e.kick_right and "lovely_kick_right" or "lovely_kick_left"),
            e.kick_step, (e.mult or 1) + e.kick_gain, e.rounds or 0,
        } }
    end

    local function calculate(self, card, ctx)
        local e = card.ability.extra
        if ctx.modify_scoring_hand then
            -- Never promote a non-scoring kicker; keep the eligible edge.
            local target = scoring_edge(e, ctx)
            if not ctx.blueprint and target and ctx.other_card ~= target then
                return { remove_from_hand = true }
            end
            return
        end
        if not ctx.blueprint and not ctx.retrigger_joker then
            if ctx.end_of_round and ctx.main_eval and not ctx.individual and not ctx.repetition then
                reset_round(card)
            elseif ctx.before and ctx.cardarea == G.jokers then
                e.kick_scored = nil
                if changes_type and is_first_hand() then protean(card, ctx.scoring_hand and ctx.scoring_hand[1]) end
                if changes_type then shout(card, ctx, gmax and gmax_lines or type_lines) end
            elseif ctx.individual and ctx.cardarea == G.play and not e.kick_scored
                and ctx.other_card == scoring_edge(e, ctx) and not ctx.other_card.debuff then
                -- Count a real scoring event only once, even with Red Seals.
                e.kick_scored = true
                e.kick_hits = e.kick_hits + 1
                local suit = ctx.other_card.base and ctx.other_card.base.suit
                local matched = changes_type and suit_types[suit] and suit_types[suit] == pokermon.get_type(card)
                e.kick_gain = e.kick_gain + e.kick_step * e.kick_hits * (matched and 2 or 1)
            elseif ctx.after and e.kick_scored then
                e.kick_right = not e.kick_right
                e.kick_scored = nil
            end
            if gmax then update_gmax(card, ctx) end
        end
        if ctx.joker_main then
            if gmax then return { Xmult = 1 + e.kick_gain } end
            return { mult = e.mult + e.kick_gain }
        end
        if evolution and not ctx.blueprint and not ctx.retrigger_joker then
            return pokermon.level_evo(self, card, ctx, evolution)
        end
    end

    return {
        name = name, designer = "Licaiwei", gen = 8, stage = stage, cost = cost,
        rarity = stage == "Basic" and 2 or "poke_safari", ptype = "Fire",
        blueprint_compat = true, perishable_compat = stage == "Two", eternal_compat = true,
        poke_custom_values_to_keep = changes_type and { "kick_old_type", "kick_old_sticker", "kick_right" } or nil,
        config = { extra = extra }, loc_vars = loc_vars, calculate = calculate, load = load_old,
        attributes = evolution and { "mult", "round_evo" } or { gmax and "xmult" or "mult", "types" },
    }
end

local scorbunny = family("scorbunny", "Basic", 4, 10, 1, 5, "j_lovely_raboot")
local raboot = family("raboot", "One", 6, 20, 2, 5, "j_lovely_cinderace")
local cinderace = family("cinderace", "Two", 8, 30, 3)
cinderace.gmax = has_gmax and "gmax_cinderace" or nil

local gmax_cinderace = family("gmax_cinderace", "Gigantamax", 12, nil, 1)
gmax_cinderace.rarity = "agar_gmax"
gmax_cinderace.dependencies = { "Agarmons" }
gmax_cinderace.atlas = "jokers"
gmax_cinderace.poke_no_custom_atlas = true
gmax_cinderace.pos = { x = 10, y = 0 }
gmax_cinderace.soul_pos = { x = 11, y = 0 }
gmax_cinderace.display_size = { w = 71 * 1.2, h = 95 * 1.2 }
gmax_cinderace.in_pool = function() return false end

local list = { scorbunny, raboot, cinderace }
if has_gmax then list[#list + 1] = gmax_cinderace end
return {
    name = "Scorbunny Family",
    enabled = true,
    list = list,
}
