local function change_hand_size(delta)
    return function(self, card, from_debuff)
        G.hand:change_size(delta)
    end
end

local function migrate_mega_hand(card_table)
    local extra = card_table and card_table.ability and card_table.ability.extra
    if extra and extra.diff_per == nil and G.E_MANAGER then
        G.E_MANAGER:add_event(Event({
            trigger = "immediate",
            func = function()
                if G.hand then G.hand:change_size(-1) end
                return true
            end,
        }))
    end
end

local function play_info(context)
    local cards = context and context.full_hand
    if not cards and G.play and G.play.cards and G.play.cards[1] then
        cards = G.play.cards
    end
    if cards then
        return #cards, G.hand and #G.hand.cards or 0, cards
    end

    local selected = G.hand and G.hand.highlighted or {}
    local total = G.hand and #G.hand.cards or 0
    return #selected, math.max(0, total - #selected), selected
end

local function boost_cards(cards, amount)
    if amount <= 0 then return 0 end
    local count = 0
    for _, c in ipairs(cards or {}) do
        if c.ability then
            c.ability.perma_bonus = (c.ability.perma_bonus or 0) + amount
            c:juice_up(0.3, 0.3)
            count = count + 1
        end
    end
    return count
end

local function chips_of(cards)
    local total = 0
    for _, c in ipairs(cards or {}) do
        if c.get_chip_bonus then
            total = total + (c:get_chip_bonus() or 0)
        end
    end
    return total
end

local chespin = {
    name = "chespin",
    designer = "Licaiwei",
    config = { extra = { bonus = 5, rounds = 0 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.bonus, math.max(0, self.config.evo_rqmt - (e.rounds or 0)) } }
    end,
    rarity = 2,
    cost = 4,
    gen = 6,
    stage = "Basic",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local played, held, cards = play_info(context)
            if played < held then
                boost_cards(cards, e.bonus or 5)
            end
        end

        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            e.rounds = (e.rounds or 0) + 1
        end

        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_quilladin",
            e.rounds or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = change_hand_size(1),
    remove_from_deck = change_hand_size(-1),
    attributes = { "chips", "hand_size", "modify_card", "scaling_evo" },
}

local quilladin = {
    name = "quilladin",
    designer = "Licaiwei",
    config = { extra = { per = 3, boosted = 0 }, evo_rqmt = 20 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.per, e.boosted or 0, self.config.evo_rqmt } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 6,
    stage = "One",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local played, held, cards = play_info(context)
            local gap = held - played
            if gap > 0 then
                local count = boost_cards(cards, (e.per or 3) * gap)
                e.boosted = (e.boosted or 0) + count
            end
        end

        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_chesnaught",
            e.boosted or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    add_to_deck = change_hand_size(1),
    remove_from_deck = change_hand_size(-1),
    attributes = { "chips", "hand_size", "modify_card", "scaling_evo" },
}

local chesnaught = {
    name = "chesnaught",
    designer = "Licaiwei",
    config = { extra = { less_per = 3, more_rate = 0.25 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.less_per, math.floor((e.more_rate or 0.25) * 100) } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 6,
    stage = "Two",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    megas = { "mega_chesnaught" },
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local played, held, cards = play_info(context)
            local gap = held - played
            if gap > 0 then
                boost_cards(cards, (e.less_per or 3) * gap)
            end
        end

        if context.joker_main then
            local played, held, cards = play_info(context)
            if played > held then
                local mult = chips_of(cards) * (e.more_rate or 0.25)
                if mult > 0 then
                    return { mult = mult }
                end
            end
        end
    end,
    add_to_deck = change_hand_size(1),
    remove_from_deck = change_hand_size(-1),
    attributes = { "chips", "mult", "hand_size", "modify_card" },
}

local mega_chesnaught = {
    name = "mega_chesnaught",
    designer = "Licaiwei",
    config = { extra = { diff_per = 5, equal_rate = 1 } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.diff_per, math.floor((e.equal_rate or 1) * 100) } }
    end,
    rarity = "poke_mega",
    cost = 12,
    gen = 6,
    stage = "Mega",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local played, held, cards = play_info(context)
            local gap = played - held
            if gap ~= 0 then
                boost_cards(cards, (e.diff_per or 5) * math.abs(gap))
            end
        end

        if context.joker_main then
            local played, held, cards = play_info(context)
            if played == held and played > 0 then
                local mult = chips_of(cards) * (e.equal_rate or 1)
                if mult > 0 then
                    return { mult = mult }
                end
            end
        end
    end,
    load = function(self, card, card_table)
        migrate_mega_hand(card_table)
    end,
    add_to_deck = change_hand_size(1),
    remove_from_deck = change_hand_size(-1),
    attributes = { "chips", "mult", "hand_size", "modify_card" },
}

return {
    name = "Chespin Line",
    enabled = true,
    list = { chespin, quilladin, chesnaught, mega_chesnaught },
}
