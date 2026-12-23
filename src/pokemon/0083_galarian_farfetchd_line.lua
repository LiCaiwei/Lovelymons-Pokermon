local LEEK = "c_poke_leek"

local function has_leek()
    return next(SMODS.find_card(LEEK)) ~= nil
end

local function has_negative_status(card)
    local ab = (card and card.ability) or {}
    return (ab.perishable or ab.rental or card.debuff) and true or false
end

local function condition_met(card)
    return has_leek() or has_negative_status(card)
end

local function fmt_x(v)
    return string.format("%.2f", (v or 1) + 1e-9)
end

local function fmt_mod(v)
    local s = string.format("%.2f", (v or 0) + 1e-9)
    return (s:gsub("0+$", ""):gsub("%.$", ""))
end

local function strike_text()
    local s = localize("lovely_star_strike_ex")
    if not s or s == "ERROR" or s == "lovely_star_strike_ex" then return "流星突击！" end
    return s
end

local function grow_at_round_end(card, context)
    if not context.end_of_round or context.game_over ~= false or not context.main_eval
        or context.blueprint then
        return
    end
    if not condition_met(card) then return end
    SMODS.scale_card(card, {
        ref_value = "Xmult",
        scalar_value = "Xmult_mod",
        message_colour = G.C.XMULT,
        no_message = true,
    })
end

local function count_one_hit(card, context)
    local e = card.ability.extra
    if not context.end_of_round or context.game_over ~= false or not context.main_eval
        or context.blueprint then
        return
    end
    local hands = (G.GAME.current_round and G.GAME.current_round.hands_played) or 0
    if hands <= 1 then
        e.one_hit = (e.one_hit or 0) + 1
    end
end

local galarian_farfetchd = {
    name = "galarian_farfetchd",
    designer = "Licaiwei&Hans",
    config = {
        extra = { Xmult = 1, Xmult_mod = 0.1, one_hit = 0 },
        evo_rqmt = 3,
    },
    lovely_energy_cap = 3,
    loc_vars = function(self, info_queue, center)
        local e = center.ability.extra
        info_queue[#info_queue + 1] = G.P_CENTERS[LEEK]
        return { vars = {
            fmt_x(e.Xmult),
            fmt_mod(e.Xmult_mod),
            math.min(e.one_hit or 0, self.config.evo_rqmt),
        } }
    end,
    rarity = 2,
    cost = 5,
    gen = 1,
    stage = "Basic",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra

        grow_at_round_end(card, context)

        if context.joker_main and (e.Xmult or 1) > 1 then
            return { x_mult = e.Xmult }
        end

        count_one_hit(card, context)

        return pokermon.scaling_evo(self, card, context, "j_lovely_sirfetchd",
            e.one_hit or 0, self.config.evo_rqmt)
    end,
    add_to_deck = function(self, card, from_debuff)
        if not from_debuff and not card.ability.extra.leek_given then
            card.ability.extra.leek_given = true
            pokermon.create_consumeable(LEEK)
        end
    end,
    attributes = { "xmult", "scaling", "holding", "condition_evo" },
}

local sirfetchd = {
    name = "sirfetchd",
    designer = "Licaiwei&Hans",
    config = {
        extra = { Xmult = 1, Xmult_mod = 0.2 },
    },
    lovely_energy_cap = 3,
    loc_vars = function(self, info_queue, center)
        local e = center.ability.extra
        info_queue[#info_queue + 1] = G.P_CENTERS[LEEK]
        return { vars = { fmt_x(e.Xmult), fmt_mod(e.Xmult_mod) } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 8,
    stage = "One",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra

        grow_at_round_end(card, context)

        if context.joker_main then
            local hands = (G.GAME.current_round and G.GAME.current_round.hands_played) or 0
            local ordinal = hands + 1
            if ordinal % 2 == 1 then
                return {
                    x_mult = (e.Xmult or 1) * 3,
                    message = strike_text(),
                    colour = G.C.XMULT,
                }
            end
            return nil
        end
    end,
    attributes = { "xmult", "scaling", "holding" },
}

return {
    name = "Galarian Farfetchd Family",
    enabled = true,
    list = { galarian_farfetchd, sirfetchd },
}
