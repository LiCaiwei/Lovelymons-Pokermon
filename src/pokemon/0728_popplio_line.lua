local tarot_keys = {
    Hearts = "c_sun",
    Diamonds = "c_star",
    Clubs = "c_moon",
    Spades = "c_world",
}

local function is_straight_name(hand_name)
    return hand_name == "Straight" or hand_name == "Straight Flush"
end

local function get_straight_endpoints(scoring_hand)
    if not scoring_hand or #scoring_hand ~= 5 then return nil end
    local ranks = {}
    local has_ace = false
    for _, scoring_card in ipairs(scoring_hand) do
        local rank = scoring_card:get_id()
        if rank == 14 then has_ace = true end
        ranks[#ranks + 1] = rank
    end
    table.sort(ranks)
    if has_ace and ranks[2] == 2 and ranks[3] == 3 and ranks[4] == 4 and ranks[5] == 5 then
        return 1, 5
    end
    for i = 1, 4 do
        if ranks[i + 1] ~= ranks[i] + 1 then return nil end
    end
    return ranks[1], ranks[5]
end

local function rank_matches_end(rank, expected)
    if expected == 1 then
        return rank == 1 or rank == 14
    end
    return rank == expected
end

local function can_extend_straight(scry_card, scoring_hand)
    if not scry_card or scry_card.debuff then return false end
    local low, high = get_straight_endpoints(scoring_hand)
    if not low then return false end
    local rank = scry_card:get_id()
    return rank_matches_end(rank, low - 1) or rank_matches_end(rank, high + 1)
end

local function matching_scry_count(scoring_hand)
    if not G.poke_scry_view or not G.poke_scry_view.cards then return 0 end
    local count = 0
    for _, scoring_card in ipairs(scoring_hand) do
        if not scoring_card.debuff then
            for _, scry_card in ipairs(G.poke_scry_view.cards) do
                if scry_card:get_id() == scoring_card:get_id() then
                    count = count + 1
                    break
                end
            end
        end
    end
    return count
end

local function create_suit_tarot(card, negative)
    if not G.poke_scry_view or not G.poke_scry_view.cards or not G.poke_scry_view.cards[1] then return end
    if not negative and #G.consumeables.cards >= G.consumeables.config.card_limit then return end
    local key = tarot_keys[G.poke_scry_view.cards[1].base.suit]
    if not key then return end
    local created = SMODS.create_card({
        set = "Tarot",
        key = key,
        area = G.consumeables,
        key_append = "lovely_popplio",
    })
    if created then
        G.consumeables:emplace(created)
        if negative then
            created:set_edition({negative = true}, true)
        end
        card:juice_up(0.3, 0.4)
    end
end

local popplio = {
    name = "popplio",
    pokermon_sprite = "popplio",
    config = {extra = {scry = 2, mult = 15, rounds = 5}},
    load = function(self, card)
        if card.ability and card.ability.extra and card.ability.extra.rounds == nil then
            card.ability.extra.rounds = 5
        end
    end,
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = {set = "Other", key = "scry_cards"}
        return {vars = {
            card.ability.extra.scry,
            card.ability.extra.mult,
            card.ability.extra.rounds or 5,
        }}
    end,
    rarity = 2,
    cost = 6,
    stage = "Basic",
    ptype = "Water",
    gen = 7,
    blueprint_compat = true,
    calculate = function(self, card, context)
        local evolution
        if context.joker_main and context.scoring_hand then
            local count = matching_scry_count(context.scoring_hand)
            if count > 0 then
                return {
                    mult = count * card.ability.extra.mult,
                }
            end
        end
        local evolution = pokermon.level_evo(self, card, context, "j_lovely_brionne")
        if evolution then
            return evolution
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        G.GAME.poke_scry_amount = (G.GAME.poke_scry_amount or 0) + card.ability.extra.scry
    end,
    remove_from_deck = function(self, card, from_debuff)
        G.GAME.poke_scry_amount = math.max(0, (G.GAME.poke_scry_amount or 0) - card.ability.extra.scry)
    end,
}

local brionne = {
    name = "brionne",
    pokermon_sprite = "brionne",
    config = {extra = {scry = 2, mult = 15, straights = 0}, evo_rqmt = 6},
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = {set = "Other", key = "scry_cards"}
        info_queue[#info_queue + 1] = {set = "Other", key = "lovely_liquid_voice"}
        return {vars = {
            card.ability.extra.scry,
            card.ability.extra.mult,
            card.ability.extra.straights,
            self.config.evo_rqmt,
        }}
    end,
    rarity = "poke_safari",
    cost = 8,
    stage = "One",
    ptype = "Water",
    gen = 7,
    blueprint_compat = true,
    calculate = function(self, card, context)
        if context.before and is_straight_name(context.scoring_name) then
            card.ability.extra.straights = card.ability.extra.straights + 1
            create_suit_tarot(card, false)
        end
        if context.joker_main and context.scoring_hand then
            local count = matching_scry_count(context.scoring_hand)
            if count > 0 then
                return {
                    mult = count * card.ability.extra.mult,
                }
            end
        end
        local evolution = pokermon.scaling_evo(self, card, context, "j_lovely_primarina",
            card.ability.extra.straights, self.config.evo_rqmt)
        if evolution then
            return evolution
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        G.GAME.poke_scry_amount = (G.GAME.poke_scry_amount or 0) + card.ability.extra.scry
    end,
    remove_from_deck = function(self, card, from_debuff)
        G.GAME.poke_scry_amount = math.max(0, (G.GAME.poke_scry_amount or 0) - card.ability.extra.scry)
    end,
}

local primarina = {
    name = "primarina",
    pokermon_sprite = "primarina",
    config = {extra = {scry = 2, xmult = 3}},
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = {set = "Other", key = "scry_cards"}
        info_queue[#info_queue + 1] = {set = "Other", key = "lovely_liquid_voice"}
        info_queue[#info_queue + 1] = {set = "Other", key = "lovely_straight_extend"}
        return {vars = {
            card.ability.extra.scry,
            card.ability.extra.xmult,
        }}
    end,
    rarity = "poke_safari",
    cost = 10,
    stage = "Two",
    ptype = "Water",
    gen = 7,
    blueprint_compat = true,
    calculate = function(self, card, context)
        if context.before and is_straight_name(context.scoring_name) then
            create_suit_tarot(card, true)
        end
        if context.individual and context.cardarea == G.poke_scry_view
            and not context.before and not context.after and not context.end_of_round
            and can_extend_straight(context.other_card, context.scoring_hand) then
            return {
                xmult = card.ability.extra.xmult,
            }
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        G.GAME.poke_scry_amount = (G.GAME.poke_scry_amount or 0) + card.ability.extra.scry
    end,
    remove_from_deck = function(self, card, from_debuff)
        G.GAME.poke_scry_amount = math.max(0, (G.GAME.poke_scry_amount or 0) - card.ability.extra.scry)
    end,
}

return {
    name = "Popplio Line",
    enabled = true,
    list = {popplio, brionne, primarina},
}
