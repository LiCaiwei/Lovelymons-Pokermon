local has_gmax = (SMODS.Rarities and SMODS.Rarities["agar_gmax"]) and true or false

local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function held_king(card, context)
    return context.individual and not context.end_of_round
        and context.cardarea == G.hand
        and context.other_card
        and context.other_card:get_id() == 13
end

local rookidee = {
    name = "rookidee",
    config = {extra = {mult = 5, rounds = 5}},
    load = function(self, card)
        if card.ability and card.ability.extra and card.ability.extra.rounds == nil then
            card.ability.extra.rounds = 5
        end
    end,
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {e.mult, e.rounds or 5}}
    end,
    rarity = 1,
    cost = 4,
    gen = 8,
    stage = "Basic",
    ptype = "Colorless",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        if held_king(card, context) then
            if context.other_card.debuff then
                return {
                    message = localize("k_debuffed"),
                    colour = G.C.RED,
                    card = card,
                }
            end
            return {
                h_mult = card.ability.extra.mult,
                card = card,
            }
        end
        local evolution = pokermon.level_evo(self, card, context, "j_lovely_corvisquire")
        if evolution then
            return evolution
        end
    end,
    attributes = {"mult", "rank", "king", "round_evo"},
}

local corvisquire = {
    name = "corvisquire",
    config = {extra = {xmult = 1.25, steel = 0, escale = 0.25}, evo_rqmt = 20},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {e.xmult, self.config.evo_rqmt, e.steel or 0}}
    end,
    rarity = 3,
    cost = 6,
    gen = 8,
    stage = "One",
    ptype = "Colorless",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        if context.individual and not context.end_of_round
            and context.cardarea == G.hand
            and context.other_card
            and SMODS.has_enhancement(context.other_card, "m_steel")
            and not context.other_card.debuff
            and not context.blueprint then
            card.ability.extra.steel = (card.ability.extra.steel or 0) + 1
        end
        if held_king(card, context) then
            if context.other_card.debuff then
                return {
                    message = localize("k_debuffed"),
                    colour = G.C.RED,
                    card = card,
                }
            end
            return {
                x_mult = card.ability.extra.xmult,
                card = card,
            }
        end
        local evolution = pokermon.scaling_evo(self, card, context, "j_lovely_corviknight",
            card.ability.extra.steel or 0, self.config.evo_rqmt)
        if evolution then
            return evolution
        end
    end,
    attributes = {"xmult", "rank", "king", "enhancements", "scaling_evo"},
}

local corviknight = {
    name = "corviknight",
    config = {extra = {xmult = 1.5, escale = 0.25}},
    loc_vars = function(self, info_queue, card)
        return {vars = {card.ability.extra.xmult}}
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 8,
    stage = "Two",
    ptype = "Metal",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    gmax = has_gmax and "gmax_corviknight" or nil,
    calculate = function(self, card, context)
        if held_king(card, context) then
            if context.other_card.debuff then
                return {
                    message = localize("k_debuffed"),
                    colour = G.C.RED,
                    card = card,
                }
            end
            return {
                x_mult = card.ability.extra.xmult,
                card = card,
            }
        end
    end,
    attributes = {"xmult", "rank", "king"},
}

local gmax_corviknight = {
    name = "gmax_corviknight",
    dependencies = { "Agarmons" },
    config = {extra = {xmult = 2, escale = 0.25}},
    loc_vars = function(self, info_queue, card)
        return {vars = {card.ability.extra.xmult}}
    end,
    rarity = "agar_gmax",
    cost = 12,
    gen = 8,
    stage = "Gigantamax",
    ptype = "Metal",
    display_size = {w = 71 * 1.2, h = 95 * 1.2},
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    in_pool = function(self) return false end,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers then
            card.lovely_gmax_corviknight_shout = false
            if not context.blueprint and not context.retrigger_joker then
                for _, c in ipairs((G.hand and G.hand.cards) or {}) do
                    if c:get_id() == 13 and not c.debuff then
                        card.lovely_gmax_corviknight_shout = true
                        card_eval_status_text(card, "extra", nil, nil, nil, {
                            message = shout_text("lovely_gmaxmove_gmax_corviknight", "超极巨旋风袭卷！"),
                            colour = (G.C.RARITY and G.C.RARITY["agar_gmax"]) or G.C.RED,
                        })
                        break
                    end
                end
            end
        end
        if held_king(card, context) then
            if context.other_card.debuff then
                return {
                    message = localize("k_debuffed"),
                    colour = G.C.RED,
                    card = card,
                }
            end
            return {
                x_mult = card.ability.extra.xmult,
                card = card,
            }
        end
    end,
    lovely_own_callout = true,
    attributes = {"xmult", "rank", "king"},
}

local list = {rookidee, corvisquire, corviknight}
if has_gmax then list[#list + 1] = gmax_corviknight end
return {
    name = "Rookidee Line",
    enabled = true,
    list = list,
}