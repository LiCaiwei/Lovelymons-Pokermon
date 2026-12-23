local function is_hazard(c)
    return c and SMODS.has_enhancement(c, "m_poke_hazard")
end

local function is_enhanced(c)
    return c and c.ability and (c.ability.set == 'Enhanced' or c.config.center.set == 'Enhanced' or c.config.center.key ~= 'c_base')
end

local function hazard_info(info_queue)
    info_queue[#info_queue + 1] = { set = "Other", key = "hazard_level", vars = pokermon.get_hazard_level_vars() }
    if G.P_CENTERS and G.P_CENTERS.m_poke_hazard then
        info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_hazard
    end
end

local function hazard_up(self, card, from_debuff)
    pokermon.change_hazard_level(card.ability.extra.hazard_level or 1)
end

local function hazard_down(self, card, from_debuff)
    pokermon.change_hazard_level(-(card.ability.extra.hazard_level or 1))
end

local function note_destroyed(card)
    if not card or not card.playing_card or card.lovely_destroy_counted then return end
    if not (card.ability and card.ability.set == 'Enhanced') then return end
    card.lovely_destroy_counted = true
    if not G.jokers then return end
    local gain = is_hazard(card) and 20 or 10
    for _, j in ipairs(G.jokers.cards) do
        local key = j.config and j.config.center and j.config.center.key
        if key == "j_lovely_hisuian_qwilfish" or key == "j_lovely_overqwil" then
            if j.ability.extra then
                j.ability.extra.chips = (j.ability.extra.chips or 0) + gain
            end
        end
    end
end

local function note_removed(cards)
    for _, c in ipairs(cards or {}) do
        note_destroyed(c)
    end
end

if not _G.__lovely_destroy_hook and Card and Card.start_dissolve then
    _G.__lovely_destroy_hook = true
    local orig_dissolve = Card.start_dissolve
    function Card:start_dissolve(...)
        note_destroyed(self)
        return orig_dissolve(self, ...)
    end
end

local function evolve_target(card)
    local key = "j_lovely_overqwil"
    if G.P_CENTERS and G.P_CENTERS[key] then return key end
    local prefix = card and card.config and card.config.center and card.config.center.poke_custom_prefix
    if G.P_CENTERS and prefix then
        local candidate = "j_" .. prefix .. "_overqwil"
        if G.P_CENTERS[candidate] then return candidate end
    end
    if G.P_CENTERS then
        for k, c in pairs(G.P_CENTERS) do
            if c and c.name == "overqwil" and k:sub(1, 2) == "j_" then
                return k
            end
        end
    end
    return nil
end

local function can_evolve_now(card, context)
    if not context or not context.evolution or context.blueprint then return false end
    if card and card.gone then return false end
    if G.jokers and next(SMODS.find_card("j_poke_everstone")) then return false end
    return true
end

local hisuian_qwilfish = {
    name = "hisuian_qwilfish",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, per = 10, hazard_multi = 2, chips = 0 }, evo_rqmt = 160 },
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        return { vars = { e.hazard_level, e.per, e.per * e.hazard_multi, e.chips or 0,
            self.config.evo_rqmt } }
    end,
    rarity = 2,
    cost = 4,
    gen = 8,
    stage = "Basic",
    ptype = "Dark",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.remove_playing_cards and not context.blueprint then
            note_removed(context.removed)
        end
        local ret
        if context.joker_main and (e.chips or 0) > 0 then
            ret = { chips = e.chips }
        end
        -- Some Pokermon versions do not emit the evolution context on the
        -- same scoring pass that reaches the threshold. Check once here too.
        if context.joker_main and (e.chips or 0) >= self.config.evo_rqmt
            and pokermon.can_evolve(self, card, context, "j_lovely_overqwil", true) then
            ret = ret or {}
            ret.message = pokermon.evolve(card, "j_lovely_overqwil")
            return ret
        end
        local goal = self.config.evo_rqmt or 160
        local target = evolve_target(card)
        local evo
        if target then
            evo = pokermon.scaling_evo(self, card, context, target, e.chips or 0, goal)
        end
        if not evo and target and (e.chips or 0) >= goal and can_evolve_now(card, context) then
            pokermon.evolve(card, target)
            evo = true
        end
        if evo then
            ret = ret or {}
            if type(evo) == "table" and evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = hazard_up,
    remove_from_deck = hazard_down,
    poke_custom_values_to_keep = { "chips" },
    attributes = { "hazards", "chips", "scaling_evo" },
}

local overqwil = {
    name = "overqwil",
    designer = "Licaiwei",
    config = { extra = { hazard_level = 1, hazard_max = 1, per = 10, hazard_multi = 2, chips = 0, share = 0.25 } },
    loc_vars = function(self, info_queue, card)
        hazard_info(info_queue)
        local e = card.ability.extra
        return { vars = { e.hazard_level, e.per, e.per * e.hazard_multi, e.chips or 0,
            math.floor((e.chips or 0) * e.share), math.floor(e.share * 100 + 0.5) } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 8,
    stage = "One",
    ptype = "Dark",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    hazard_poke = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.remove_playing_cards and not context.blueprint then
            note_removed(context.removed)
        end
        if context.individual and context.cardarea == G.play and is_hazard(context.other_card) then
            local share = math.floor((e.chips or 0) * e.share)
            if share > 0 then return { chips = share } end
        end
        if context.joker_main and (e.chips or 0) > 0 then
            return { chips = e.chips }
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        pokermon.change_hazard_max(card.ability.extra.hazard_max or 1)
        pokermon.change_hazard_level(card.ability.extra.hazard_level or 1)
    end,
    remove_from_deck = function(self, card, from_debuff)
        pokermon.change_hazard_max(-(card.ability.extra.hazard_max or 1))
        pokermon.change_hazard_level(-(card.ability.extra.hazard_level or 1))
    end,
    attributes = { "hazards", "chips" },
}

return {
    name = "Qwilfish Line",
    enabled = true,
    list = { hisuian_qwilfish, overqwil },
}
