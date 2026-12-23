local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function get_two_pair_ranks(scoring_hand)
    if not scoring_hand then return nil end
    local counts = {}
    for _, scoring_card in ipairs(scoring_hand) do
        local rank = scoring_card:get_id()
        if type(rank) == "number" and rank > 0 then
            counts[rank] = (counts[rank] or 0) + 1
        end
    end
    local pair_ranks = {}
    for rank, count in pairs(counts) do
        if count >= 2 then
            pair_ranks[#pair_ranks + 1] = rank
        end
    end
    if #pair_ranks ~= 2 then return nil end
    table.sort(pair_ranks)
    return pair_ranks[1], pair_ranks[2]
end

local function pair_rank_gap(low_rank, high_rank)
    local function rank_value(rank)
        if rank >= 11 and rank <= 13 then return 10 end
        if rank == 14 then return 11 end
        return rank
    end

    return math.max(0, rank_value(high_rank) - rank_value(low_rank))
end

local function pair_counts(scoring_hand, low_rank, high_rank)
    local low_n, high_n = 0, 0
    for _, c in ipairs(scoring_hand or {}) do
        if not c.debuff then
            local rank = c:get_id()
            if rank == low_rank then
                low_n = low_n + 1
            elseif rank == high_rank then
                high_n = high_n + 1
            end
        end
    end
    return low_n, high_n
end

local function has_rank_card(hand, rank)
    for _, c in ipairs(hand or {}) do
        if c and not c.debuff and c:get_id() == rank then return true end
    end
    return false
end

local litten = {
    name = "litten",
    designer = "Licaiwei",
    config = {extra = {high_mult = 5, rounds = 0}, evo_rqmt = 5},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {
            e.high_mult,
            math.max(0, self.config.evo_rqmt - (e.rounds or 0)),
        }}
    end,
    rarity = 2,
    cost = 4,
    gen = 7,
    stage = "Basic",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret

        if context.before and context.cardarea == G.jokers and not context.blueprint
            and context.scoring_name == "Two Pair" then
            local hand = context.scoring_hand or context.full_hand
            local low_rank, high_rank = get_two_pair_ranks(hand)
            if high_rank and has_rank_card(hand, high_rank) then
                card_eval_status_text(card, "extra", nil, nil, nil,
                    { message = shout_text("lovely_litten_ex", "击掌奇袭！"), colour = G.C.MULT })
            end
        end

        if context.individual and context.cardarea == G.play
            and context.scoring_name == "Two Pair"
            and context.other_card and not context.other_card.debuff then
            local hand = context.scoring_hand or context.full_hand
            local low_rank, high_rank = get_two_pair_ranks(hand)
            if high_rank and context.other_card:get_id() == high_rank then
                ret = { mult = e.high_mult }
            end
        end

        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            e.rounds = (e.rounds or 0) + 1
        end

        local evolution = pokermon.scaling_evo(self, card, context, "j_lovely_torracat",
            e.rounds or 0, self.config.evo_rqmt)
        if evolution then
            return evolution
        end
        return ret
    end,
    attributes = {"mult", "scaling_evo"},
}

local torracat = {
    name = "torracat",
    designer = "Licaiwei",
    config = {extra = {high_mult = 8, low_chips = 30, two_pairs = 0}, evo_rqmt = 12},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {
            e.high_mult,
            e.low_chips,
            e.two_pairs or 0,
            self.config.evo_rqmt,
        }}
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 7,
    stage = "One",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret

        if context.before and context.cardarea == G.jokers then
            if context.scoring_name == "Two Pair" and not context.blueprint then
                e.two_pairs = (e.two_pairs or 0) + 1
                local hand = context.scoring_hand or context.full_hand
                local low_rank, high_rank = get_two_pair_ranks(hand)
                if high_rank and (has_rank_card(hand, high_rank) or has_rank_card(hand, low_rank)) then
                    card_eval_status_text(card, "extra", nil, nil, nil,
                        { message = shout_text("lovely_litten_ex", "击掌奇袭！"), colour = G.C.MULT })
                end
            end
        end

        if context.individual and context.cardarea == G.play
            and context.scoring_name == "Two Pair"
            and context.other_card and not context.other_card.debuff then
            local hand = context.scoring_hand or context.full_hand
            local low_rank, high_rank = get_two_pair_ranks(hand)
            if high_rank then
                local rank = context.other_card:get_id()
                if rank == high_rank then
                    ret = { mult = e.high_mult }
                elseif rank == low_rank then
                    ret = { chips = e.low_chips }
                end
            end
        end

        local evolution = pokermon.scaling_evo(self, card, context, "j_lovely_incineroar",
            e.two_pairs or 0, self.config.evo_rqmt)
        if evolution then
            return evolution
        end
        return ret
    end,
    attributes = {"mult", "chips", "scaling_evo"},
}

local incineroar = {
    name = "incineroar",
    designer = "Licaiwei",
    config = {extra = {high_mult = 8, low_chips = 30, x_per_rank = 0.05}},
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {vars = {
            e.high_mult,
            e.low_chips,
            e.x_per_rank,
        }}
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 7,
    stage = "Two",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.before and context.cardarea == G.jokers and not context.blueprint
            and context.scoring_name == "Two Pair" then
            local hand = context.scoring_hand or context.full_hand
            local low_rank, high_rank = get_two_pair_ranks(hand)
            if high_rank and low_rank
                and (has_rank_card(hand, high_rank) or has_rank_card(hand, low_rank)) then
                card_eval_status_text(card, "extra", nil, nil, nil,
                    { message = shout_text("lovely_litten_ex", "击掌奇袭！"), colour = G.C.MULT })
            end
        end

        if context.individual and context.cardarea == G.play
            and context.scoring_name == "Two Pair"
            and context.other_card and not context.other_card.debuff then
            local hand = context.scoring_hand or context.full_hand
            local low_rank, high_rank = get_two_pair_ranks(hand)
            if high_rank and low_rank then
                local rank = context.other_card:get_id()
                local ret
                if rank == high_rank then
                    ret = { mult = e.high_mult }
                elseif rank == low_rank then
                    ret = { chips = e.low_chips }
                end
                if ret then
                    local gap = pair_rank_gap(low_rank, high_rank)
                    if gap > 0 then ret.x_mult = 1 + gap * e.x_per_rank end
                    return ret
                end
            end
        end
    end,
    attributes = {"mult", "chips", "xmult"},
}

return {
    name = "Litten Line",
    enabled = true,
    list = {litten, torracat, incineroar},
}
