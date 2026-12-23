local function is_stone(c)
    return c and SMODS.has_enhancement(c, "m_stone")
end

local function is_steel(c)
    return c and SMODS.has_enhancement(c, "m_steel")
end

local function hand_counts()
    local stone, steel = 0, 0
    for _, c in ipairs((G.hand and G.hand.cards) or {}) do
        if is_stone(c) then stone = stone + 1 end
        if is_steel(c) then steel = steel + 1 end
    end
    return stone, steel
end

local function leftmost_stone(cards)
    for _, c in ipairs(cards or {}) do
        if is_stone(c) then return c end
    end
end

local bergmite = {
    name = "bergmite",
    designer = "Licaiwei",
    config = { extra = { chips = 50, per = 25, steel_scored = 0, stone_scored = 0 }, evo_rqmt = 12 },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_stone
            info_queue[#info_queue + 1] = G.P_CENTERS.m_steel
        end
        local e = card.ability.extra
        local stone, steel = hand_counts()
        return { vars = { e.chips, e.per, e.chips + (stone + steel) * e.per,
            math.max(0, self.config.evo_rqmt - (e.steel_scored or 0)),
            math.max(0, self.config.evo_rqmt - (e.stone_scored or 0)) } }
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
        local ret
        if context.individual and context.cardarea == G.play then
            if is_steel(context.other_card) then
                if not context.blueprint then e.steel_scored = (e.steel_scored or 0) + 1 end
            elseif is_stone(context.other_card) then
                if not context.blueprint then e.stone_scored = (e.stone_scored or 0) + 1 end
            end
        end
        if context.joker_main then
            local stone, steel = hand_counts()
            ret = { chips = e.chips + (stone + steel) * e.per }
        end
        local target
        if (e.stone_scored or 0) >= self.config.evo_rqmt then
            target = "j_lovely_hisuian_avalugg"
        elseif (e.steel_scored or 0) >= self.config.evo_rqmt then
            target = "j_lovely_avalugg"
        end
        if target and pokermon.can_evolve(self, card, context, target) then
            ret = ret or {}
            ret.message = pokermon.evolve(card, target)
        end
        if target and pokermon.can_evolve(self, card, context, target, true) and e.juiced_target ~= target then
            e.juiced_target = target
            local eval = function(c)
                local x = c.ability.extra
                local cfg = c.config.center.config
                local cur
                if (x.stone_scored or 0) >= (cfg.evo_rqmt or 12) then
                    cur = "j_lovely_hisuian_avalugg"
                elseif (x.steel_scored or 0) >= (cfg.evo_rqmt or 12) then
                    cur = "j_lovely_avalugg"
                end
                return x.juiced_target == target and cur == target
                    and not next(SMODS.find_card("j_poke_everstone"))
            end
            juice_card_until(card, eval, true)
        end
        return ret
    end,
    attributes = { "chips", "enhancements", "scaling_evo" },
}

local avalugg = {
    name = "avalugg",
    designer = "Licaiwei",
    config = { extra = { chips = 100, per = 50 } },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_stone
            info_queue[#info_queue + 1] = G.P_CENTERS.m_steel
        end
        local e = card.ability.extra
        local stone, steel = hand_counts()
        return { vars = { e.chips, e.per, e.chips + (stone + steel) * e.per } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 6,
    stage = "One",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.pre_discard and context.full_hand and not context.blueprint
            and G.GAME.current_round.discards_used == 0 and #context.full_hand == 1 then
            local target = context.full_hand[1]
            if target and target.ability and target.ability.set ~= 'Enhanced' and not target.debuff then
                G.E_MANAGER:add_event(Event({
                    trigger = 'after', delay = 0.4,
                    func = function()
                        if target and not target.gone then
                            target:set_ability(G.P_CENTERS.m_steel)
                            target:juice_up(0.5, 0.5)
                        end
                        return true
                    end
                }))
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = localize("lovely_iron_defense"), colour = G.C.CHIPS })
            end
        end
        if context.joker_main then
            local stone, steel = hand_counts()
            return { chips = e.chips + (stone + steel) * e.per }
        end
    end,
    attributes = { "chips", "enhancements" },
}

local hisuian_avalugg = {
    name = "hisuian_avalugg",
    designer = "Licaiwei",
    config = { extra = { chips = 100, per = 50 } },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_stone
            info_queue[#info_queue + 1] = G.P_CENTERS.m_steel
            info_queue[#info_queue + 1] = { set = "Other", key = "lovely_drain" }
        end
        local e = card.ability.extra
        local stone, steel = hand_counts()
        return { vars = { e.chips, e.per, e.chips + (stone + steel) * e.per } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 6,
    stage = "One",
    ptype = "Earth",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.after and context.cardarea == G.jokers and not context.blueprint
            and G.GAME.current_round.hands_played == 0 then
            local target = leftmost_stone(context.full_hand or (G.play and G.play.cards))
            if target then
                local gain = target:get_chip_bonus() or 0
                e.chips = (e.chips or 0) + gain
                card_eval_status_text(card, 'chips', gain, nil, nil,
                    { message = localize("lovely_glacial_lance"), colour = G.C.CHIPS })
                SMODS.destroy_cards({ target }, nil, true)
            end
        end
        if context.joker_main then
            local stone, steel = hand_counts()
            return { chips = e.chips + (stone + steel) * e.per }
        end
    end,
    attributes = { "chips", "enhancements", "destroy" },
}

return {
    name = "Bergmite Line",
    enabled = true,
    list = { bergmite, avalugg, hisuian_avalugg },
}