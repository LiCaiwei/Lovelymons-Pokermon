local has_gmax = (SMODS.Rarities and SMODS.Rarities["agar_gmax"]) and true or false

local FAMILY_KEYS = {
    "j_lovely_grookey",
    "j_lovely_thwackey",
    "j_lovely_rillaboom",
    "j_lovely_gmax_rillaboom",
}


local function family_present()
    if not (G.jokers and G.jokers.cards) then return false end
    for _, key in ipairs(FAMILY_KEYS) do
        if next(SMODS.find_card(key)) then return true end
    end
    return false
end

local function grass_aura_count()
    return (((G.GAME or {}).agar_type_auras or {}).Grass) or 0
end

local function sync_grass_field()
    if not (G.GAME and AG and AG.effects and AG.effects.activate_type_aura) then return end
    local want = family_present()
    local have = G.GAME.lovely_grass_field
    if want and not have then
        G.GAME.lovely_grass_field = true
        AG.effects.activate_type_aura("Grass")
    elseif not want and have then
        G.GAME.lovely_grass_field = nil
        if grass_aura_count() > 0 then
            AG.effects.deactivate_type_aura("Grass")
        end
    end
end

local function defer_sync()
    if AG and AG.defer then
        AG.defer(sync_grass_field)
    else
        sync_grass_field()
    end
end

local function field_add(self, card, from_debuff)
    defer_sync()
end

local function field_remove(self, card, from_debuff)
    defer_sync()
end

local function charge_random()
    local pool = {}
    for _, target in ipairs(G.jokers.cards) do
        local t = pokermon.get_type(target)
        if t and not target.debuff and pokermon.energy.can_apply_energy(target, t) then
            pool[#pool+1] = target
        end
    end
    if #pool > 0 then
        local target = pseudorandom_element(pool, pseudoseed("lovely_drum"))
        pokermon.energy.increase(target, pokermon.get_type(target), 1, false)
    end
end

-- Cache the preceding rank for copies and retriggers of the same scoring card.
local beats = setmetatable({}, {__mode = "k"})
local function consecutive_rank(hand)
    local last
    for _, c in ipairs(hand or {}) do
        if c and not c.debuff then
            local rank = not SMODS.has_no_rank(c) and c:get_id() or nil
            if rank and rank == last then return true end
            last = rank
        end
    end
    return false
end
local function make(name, stage, rarity, cost, mult, permanent, factor, evolution)
    local giant = name == "gmax_rillaboom"
    local function fresh()
        return {mult = mult, drum_bonus = permanent, drum_factor = factor,
            rounds = evolution and 5 or nil, drum_version = 1}
    end
    local function calculate(self, card, ctx)
        local e = card.ability.extra
        if ctx.end_of_round and ctx.main_eval and not ctx.blueprint then
            e.last_rank, beats[card] = nil, nil
        elseif ctx.before then
            beats[card] = nil
            if giant and not ctx.blueprint
                and consecutive_rank(ctx.scoring_hand or ctx.full_hand) then
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = localize("lovely_drum_solo"), colour = G.C.RED,
                })
            end
        elseif ctx.after then
            beats[card] = nil
        elseif ctx.individual and ctx.cardarea == G.play and not ctx.end_of_round then
            local other = ctx.other_card
            if not other or other.debuff then return end
            local rank = not SMODS.has_no_rank(other) and other:get_id() or nil
            local beat = beats[card]
            if not beat or beat.other ~= other then
                beat = {other = other, hit = rank and rank == e.last_rank}
                beats[card] = beat
            end
            if not ctx.blueprint then e.last_rank = rank end
            if not beat.hit then return end
            if giant then
                charge_random()
            elseif e.drum_bonus then
                other.ability.perma_bonus = (other.ability.perma_bonus or 0) + e.drum_bonus
                e.drum_granted = (e.drum_granted or 0) + e.drum_bonus
            end
            return {mult = e.mult, xmult = e.drum_factor}
        end
        if evolution then return pokermon.level_evo(self, card, ctx, evolution) end
    end
    return {
        name = name, designer = not giant and "Licaiwei" or nil,
        rarity = rarity, cost = cost, gen = 8, stage = stage, ptype = "Grass",
        config = {extra = fresh()},
        blueprint_compat = true, perishable_compat = false, eternal_compat = true,
        add_to_deck = field_add, remove_from_deck = field_remove,
        attributes = giant and {"xmult","energy"} or evolution and {"mult","level_evo"} or {"mult","xmult"},
        calculate = calculate,
        load = function(self, card)
            local e = card.ability.extra
            if e.drum_version then
                if not permanent then e.drum_bonus, e.drum_granted = nil, nil end
                return
            end
            local base = fresh()
            e.drum_version, e.drum_bonus, e.drum_factor = 1, permanent, factor
            e.mult = base.mult and base.mult * ((e.mult or 4) / 4) or nil
            e.chips, e.parity_chips, e.original_energy, e.x_per_energy, e.escale = nil,nil,nil,nil,nil
        end,
        loc_vars = function(self, queue, card)
            if pokermon.add_energy_tooltip then pokermon.add_energy_tooltip(queue, card) end
            queue[#queue+1] = {set = "Other", key = "lovely_grass_field"}
            local e = card.ability.extra
            return {vars = {e.mult or 0, e.drum_bonus or 0, e.drum_factor or 1, e.rounds or 0, e.drum_granted or 0}}
        end,
    }
end

local grookey = make("grookey", "Basic", 2, 4, 8, nil, nil, "j_lovely_thwackey")
local thwackey = make("thwackey", "One", "poke_safari", 6, 12, nil, nil, "j_lovely_rillaboom")
local rillaboom = make("rillaboom", "Two", "poke_safari", 8, 15, nil, 1.3)
rillaboom.gmax = has_gmax and "gmax_rillaboom" or nil
local gmax_rillaboom = make("gmax_rillaboom", "Gigantamax",
    "agar_gmax", 12, nil, nil, 1.75)
gmax_rillaboom.dependencies = { "Agarmons" }
gmax_rillaboom.atlas = "jokers"
gmax_rillaboom.poke_no_custom_atlas = true
gmax_rillaboom.pos = {x = 14, y = 0}
gmax_rillaboom.soul_pos = {x = 15, y = 0}
gmax_rillaboom.artist = "Hao"
gmax_rillaboom.display_size = {w = 71 * 1.2, h = 95 * 1.2}
gmax_rillaboom.in_pool = function() return false end
gmax_rillaboom.lovely_own_callout = true


local list = {grookey, thwackey, rillaboom}
if has_gmax then list[#list + 1] = gmax_rillaboom end
return {
    name = "Grookey Family",
    enabled = true,
    list = list,
}
