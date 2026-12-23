local function is_hazard(c)
    return c and not c.destroyed and SMODS.has_enhancement(c, "m_poke_hazard")
end

local function hazard_total()
    local n = 0
    for _, c in ipairs(G.playing_cards or {}) do
        if is_hazard(c) then n = n + 1 end
    end
    return n
end

local function hazard_info(info_queue)
    info_queue[#info_queue + 1] = { set = "Other", key = "hazard_level", vars = pokermon.get_hazard_level_vars() }
    if G.P_CENTERS and G.P_CENTERS.m_poke_hazard then
        info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_hazard
    end
end

local function migrate_balance(card)
    local e = card and card.ability and card.ability.extra
    if not e then return end
    if e.mult_per == 3 then e.mult_per = 2 end
    if card.config and card.config.center_key == "j_lovely_paldean_wooper" and e.mult_per == 2 then e.mult_per = 1 end
    if e.x_per == 0.25 or e.x_per == 0.1 then e.x_per = 0.05 end
end

local function hazard_up(self, card, from_debuff)
    pokermon.change_hazard_level(card.ability.extra.hazard_level or 1)
end

local function hazard_down(self, card, from_debuff)
    pokermon.change_hazard_level(-(card.ability.extra.hazard_level or 1))
end

local function note_hazard_drawn()
    if not G.jokers then return end
    for _, j in ipairs(G.jokers.cards) do
        local key = j.config and j.config.center and j.config.center.key
        if key == "j_lovely_paldean_wooper" then
            local e = j.ability.extra
            e.drawn = (e.drawn or 0) + 1
        elseif key == "j_lovely_clodsire" then
            local e = j.ability.extra
            e.x_round = (e.x_round or 0) + (e.x_per or 0.1)
        end
    end
end

if not _G.__lovely_hazard_draw_hook and CardArea and CardArea.emplace then
    _G.__lovely_hazard_draw_hook = true
    local orig_emplace = CardArea.emplace
    function CardArea:emplace(card, location, stay_flipped)
        local ret = orig_emplace(self, card, location, stay_flipped)
        if self == G.hand and card and card.playing_card and is_hazard(card) then
            note_hazard_drawn()
        end
        return ret
    end
end

if not _G.__lovely_hazard_guard and SMODS.pseudorandom_probability then
    _G.__lovely_hazard_guard = true
    local orig_probability = SMODS.pseudorandom_probability
    SMODS.pseudorandom_probability = function(obj, seed, num, den, id, no_mod)
        if seed == "hazard" and next(SMODS.find_card("j_lovely_clodsire")) then
            return false
        end
        return orig_probability(obj, seed, num, den, id, no_mod)
    end
end

local paldean_wooper = {
    name = "paldean_wooper",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, mult_per = 1, drawn = 0 }, evo_rqmt = 15 },
    load = function(self, card)
        migrate_balance(card)
    end,
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        local total = hazard_total()
        return { vars = {
            e.hazard_level,
            e.mult_per,
            math.max(0, self.config.evo_rqmt - (e.drawn or 0)),
            e.mult_per * total,
        } }
    end,
    rarity = 2,
    cost = 4,
    gen = 9,
    stage = "Basic",
    ptype = "Dark",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.joker_main then
            local total = hazard_total()
            if total > 0 then
                ret = { mult = e.mult_per * total }
            end
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_clodsire",
            e.drawn or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = hazard_up,
    remove_from_deck = hazard_down,
    attributes = { "hazards", "mult", "scaling_evo" },
}

local clodsire = {
    name = "clodsire",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, mult_per = 2, x_per = 0.05, x_round = 0 } },
    load = function(self, card)
        migrate_balance(card)
    end,
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        local total = hazard_total()
        return { vars = {
            e.hazard_level,
            e.mult_per,
            e.x_per,
            e.mult_per * total,
            1 + (e.x_round or 0),
        } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 9,
    stage = "One",
    ptype = "Dark",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.joker_main then
            local ret = {}
            local total = hazard_total()
            if total > 0 then ret.mult = e.mult_per * total end
            if (e.x_round or 0) > 0 then ret.x_mult = 1 + e.x_round end
            if next(ret) then return ret end
        end
        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            e.x_round = 0
        end
    end,
    add_to_deck = hazard_up,
    remove_from_deck = hazard_down,
    attributes = { "hazards", "mult", "xmult" },
}

return {
    name = "Wooper Line",
    enabled = true,
    list = { paldean_wooper, clodsire },
}
