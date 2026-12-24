local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function rank_of(c)
    if not c or c.debuff then return nil end
    if SMODS.has_no_rank and SMODS.has_no_rank(c) then return nil end
    local id = c:get_id()
    if type(id) ~= "number" or id <= 0 then return nil end
    return id
end

local function held_same_rank(card)
    local id = rank_of(card)
    if not id then return 0 end
    local count = 0
    for _, c in ipairs((G.hand and G.hand.cards) or {}) do
        if c ~= card and rank_of(c) == id then
            count = count + 1
        end
    end
    return count
end

local function add_plays()
    if G.GAME and G.GAME.round_resets then
        G.GAME.round_resets.hands = (G.GAME.round_resets.hands or 4) + 1
    end
end

local function remove_plays()
    if G.GAME and G.GAME.round_resets then
        G.GAME.round_resets.hands = math.max(1, (G.GAME.round_resets.hands or 4) - 1)
    end
end

local function migrate_legacy_hand(card_table)
    local extra = card_table and card_table.ability and card_table.ability.extra
    local amount = extra and extra.h_size
    if amount and G.E_MANAGER then
        extra.h_size = nil
        G.E_MANAGER:add_event(Event({
            trigger = "immediate",
            func = function()
                if G.hand then G.hand:change_size(-amount) end
                return true
            end,
        }))
    end
end

local function return_card(card, context)
    if context.blueprint or not context.other_card then return end
    context.other_card.ability.return_to_hand = true
end

local function add_perma(card, field, amount)
    card.ability[field] = (card.ability[field] or 0) + amount
    card:juice_up(0.3, 0.3)
end

local pending_destroy = setmetatable({}, { __mode = "k" })
local function destroy_after(card)
    if card and not card.gone then pending_destroy[card] = true end
end

local function dartrix_target(card)
    local ex = card and card.ability and card.ability.extra
    if not ex then return nil end
    local cfg = card.config and card.config.center and card.config.center.config or {}
    if (ex.trips or 0) >= (cfg.evo_trips or 5) then return "j_lovely_hisuian_decidueye" end
    if (ex.rounds or 0) >= (cfg.evo_rounds or 5) then return "j_lovely_decidueye" end
end

local function arm_wobble(card, target)
    if not G.E_MANAGER or card.lovely_wobble == target then return end
    card.lovely_wobble = target
    G.E_MANAGER:add_event(Event({
        trigger = "ease",
        blockable = false,
        blocking = false,
        func = function()
            local ex = card and card.ability and card.ability.extra
            local live = ex and not card.gone and card.area == G.jokers
                and not next(SMODS.find_card("j_poke_everstone"))
            if not live or card.lovely_wobble ~= target
                or ex.juiced_target ~= target or dartrix_target(card) ~= target then
                if card then card.lovely_wobble = nil end
                return true
            end
            card:juice_up(0.12, 0.12)
            return false
        end,
    }))
end

local function ordered_trips(context)
    if context.scoring_name ~= "Three of a Kind" then return nil end
    local cards = context.scoring_hand or {}
    if #cards < 3 then return nil end
    return { cards[1], cards[2], cards[3] }
end

local function suits_all_different(cards)
    local seen = {}
    for _, c in ipairs(cards or {}) do
        local suit = c.base and c.base.suit
        if not suit or seen[suit] then return false end
        seen[suit] = true
    end
    return true
end

local rowlet = {
    name = "rowlet",
    designer = "Licaiwei",
    config = { extra = { plays = 1, mult = 10, rounds = 0 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.plays, e.mult, math.max(0, self.config.evo_rqmt - (e.rounds or 0)) } }
    end,
    rarity = 2,
    cost = 4,
    gen = 7,
    stage = "Basic",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret

        if context.individual and context.cardarea == G.play
            and context.scoring_name == "High Card" then
            return_card(card, context)
            ret = { mult = e.mult }
        end

        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            e.rounds = (e.rounds or 0) + 1
        end

        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_dartrix",
            e.rounds or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    load = function(self, card, card_table)
        migrate_legacy_hand(card_table)
    end,
    add_to_deck = add_plays,
    remove_from_deck = remove_plays,
    attributes = { "hands", "mult", "scaling_evo" },
}

local dartrix = {
    name = "dartrix",
    designer = "Licaiwei",
    config = { extra = { plays = 1, perma_mult = 3, x_mult = 1.3, rounds = 0, trips = 0 }, evo_rounds = 5, evo_trips = 5 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = {
            e.plays,
            e.perma_mult,
            e.x_mult,
            math.max(0, (e.evo_rounds or 5) - (e.rounds or 0)),
            e.trips or 0,
            e.evo_trips or 5,
        } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 7,
    stage = "One",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.before and context.cardarea == G.jokers and not context.blueprint
            and context.scoring_name == "Three of a Kind" then
            e.trips = (e.trips or 0) + 1
        end

        if context.individual and context.cardarea == G.play then
            if context.scoring_name == "High Card" then
                if not context.blueprint then
                    add_perma(context.other_card, "perma_mult", e.perma_mult)
                    return_card(card, context)
                end
                return { mult = e.perma_mult }
            end

            if context.scoring_name == "Three of a Kind" then
                return { x_mult = e.x_mult }
            end
        end

        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            e.rounds = (e.rounds or 0) + 1
        end

        local target = dartrix_target(card)
        if target and pokermon.can_evolve(self, card, context, target) then
            return { message = pokermon.evolve(card, target) }
        end
        if target and pokermon.can_evolve(self, card, context, target, true) then
            e.juiced_target = target
            arm_wobble(card, target)
        end
    end,
    load = function(self, card, card_table)
        migrate_legacy_hand(card_table)
    end,
    add_to_deck = add_plays,
    remove_from_deck = remove_plays,
    attributes = { "hands", "mult", "xmult", "modify_card", "scaling_evo" },
}

local decidueye = {
    name = "decidueye",
    designer = "Licaiwei",
    config = { extra = { plays = 1, perma_mult = 5, x_per_same = 0.3 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.plays, e.perma_mult, e.x_per_same } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 7,
    stage = "Two",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers then
            if not context.blueprint and context.scoring_name == "High Card" then
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = shout_text("lovely_spirit_shackle", "缝影！"),
                    colour = G.C.MULT,
                })
            end
        end
        if not (context.individual and context.cardarea == G.play and context.other_card) then return end

        local ret = {}
        local same = held_same_rank(context.other_card)
        if same > 0 then
            ret.x_mult = 1 + same * (e.x_per_same or 0.3)
        end

        if context.scoring_name == "High Card" then
            if not context.blueprint then
                add_perma(context.other_card, "perma_mult", e.perma_mult)
                context.other_card.ability.return_to_hand = true
            end
            ret.mult = (ret.mult or 0) + e.perma_mult
        end

        if next(ret) then return ret end
    end,
    load = function(self, card, card_table)
        migrate_legacy_hand(card_table)
    end,
    add_to_deck = add_plays,
    remove_from_deck = remove_plays,
    attributes = { "hands", "mult", "xmult", "modify_card" },
}

local hisuian_decidueye = {
    name = "hisuian_decidueye",
    designer = "Licaiwei",
    config = { extra = { plays = 1, chips = 30, mult = 10, x_mult = 3 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.plays, e.chips, e.mult, e.x_mult } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 7,
    stage = "Two",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.after and context.cardarea == G.jokers and not context.blueprint then
            local remove = {}
            for c in pairs(pending_destroy) do
                pending_destroy[c] = nil
                if c and not c.gone then remove[#remove + 1] = c end
            end
            if #remove > 0 then SMODS.destroy_cards(remove, nil, true) end
        end
        if context.before and context.cardarea == G.jokers then
            if not context.blueprint and ordered_trips(context) then
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = shout_text("lovely_triple_arrows", "三连箭！"),
                    colour = G.C.CHIPS,
                })
            end
        end
        if not (context.individual and context.cardarea == G.play and context.other_card) then return end

        local trips = ordered_trips(context)
        if not trips then return end

        local index
        for i, c in ipairs(trips) do
            if c == context.other_card then index = i break end
        end
        if not index then return end

        if index == 1 then
            if not context.blueprint then
                add_perma(context.other_card, "perma_bonus", e.chips)
            end
            return { chips = e.chips }
        end

        if index == 2 then
            if not context.blueprint then
                add_perma(context.other_card, "perma_mult", e.mult)
            end
            return { mult = e.mult }
        end

        if index == 3 then
            if not context.blueprint and not suits_all_different(trips) then
                destroy_after(context.other_card)
            end
            return { x_mult = e.x_mult }
        end
    end,
    load = function(self, card, card_table)
        migrate_legacy_hand(card_table)
        local extra = card_table and card_table.ability and card_table.ability.extra
        if extra then extra.x_mult = 3 end
    end,
    add_to_deck = add_plays,
    remove_from_deck = remove_plays,
    attributes = { "hands", "chips", "mult", "xmult", "modify_card", "destroy" },
}

return {
    name = "Rowlet Line",
    enabled = true,
    list = { rowlet, dartrix, decidueye, hisuian_decidueye },
}
