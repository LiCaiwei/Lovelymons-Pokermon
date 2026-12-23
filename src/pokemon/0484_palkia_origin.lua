local function palkia_joker()
    if not (G.jokers and G.jokers.cards) then return nil end
    for _, j in ipairs(G.jokers.cards) do
        local key = j.config and j.config.center and j.config.center.key
        if key == "j_lovely_palkia_origin" and not j.debuff and not j.gone then
            return j
        end
    end
end

-- Scope each projection to one evaluation, including replays of the first hand.
local active = setmetatable({}, {__mode = 'k'})
local function projected(ctx, state, area)
    local out = {}
    for k,v in pairs(ctx) do out[k] = v end
    out.scoring_hand, out.cardarea = state.all, area
    return out
end

local function cross_score(ctx, state, cards, area)
    local reverse = AG and AG.effects and AG.effects.apply_trick_room and AG.effects.apply_trick_room()
    for i = 1, #cards do
        local c = cards[reverse and (#cards + 1 - i) or i]
        if not c.gone and not c.destroyed and not c.removed then
            local copy = projected(ctx, state, area)
            copy.debuffed_calculation = c.debuff or nil
            SMODS.score_card(c, copy)
        end
    end
end

if not _G.__lovely_palkia_hook and SMODS.calculate_main_scoring and SMODS.calculate_destroying_cards then
    _G.__lovely_palkia_hook = true
    local score, destroy = SMODS.calculate_main_scoring, SMODS.calculate_destroying_cards
    SMODS.calculate_main_scoring = function(ctx, ...)
        local key = ctx.scoring_hand
        if key and not active[key] and (ctx.cardarea == G.play or ctx.cardarea == G.hand) and G.GAME.current_round.hands_played == 0 then
            local joker = palkia_joker()
            if joker then
                local state = {played = {}, held = {}, all = {}}
                for _, c in ipairs(G.play.cards) do
                    table.insert(state.played, c)
                    table.insert(state.all, c)
                end
                for _, c in ipairs(G.hand.cards) do
                    table.insert(state.held, c)
                    table.insert(state.all, c)
                end
                active[key] = state
            end
        end
        local state = active[key]
        if state and ctx.cardarea == G.play then
            -- Only real plays update cards_played. Avoid a second Mr. Mime projection.
            score(projected(ctx, state, {cards = state.played}), state.all)
            return cross_score(ctx, state, state.held, G.play)
        elseif state and ctx.cardarea == G.hand then
            score(projected(ctx, state, G.hand), ...)
            return cross_score(ctx, state, state.played, G.hand)
        end
        return score(ctx, ...)
    end

    SMODS.calculate_destroying_cards = function(ctx, destroyed, ...)
        local state = active[ctx.scoring_hand]
        if state and (ctx.cardarea == G.play or ctx.cardarea == G.hand) then
            local held = ctx.cardarea == G.hand
            if state.destroy_started then active[ctx.scoring_hand] = nil end
            state.destroy_started = true
            local area = {cards = held and state.held or state.played}
            return destroy(projected(ctx, state, area), destroyed, state.all)
        end
        return destroy(ctx, destroyed, ...)
    end
end

local palkia_origin = {
    dependencies = { "Agarmons" },
    name = "palkia_origin",
    designer = "Licaiwei",
    config = { extra = {} },
    loc_vars = function(self, info_queue, card)
        return { vars = {} }
    end,
    rarity = 4,
    cost = 30,
    gen = 4,
    stage = "Legendary",
    ptype = "Water",
    blueprint_compat = false,
    perishable_compat = true,
    eternal_compat = true,
    in_pool = function(self)
        return false
    end,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers and not context.blueprint
            and not card.debuff and G.GAME.current_round.hands_played == 0 then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_spacial_rend"), colour = G.C.FILTER })
        end
    end,
}

return {
    name = "Palkia Origin",
    enabled = true,
    list = { palkia_origin },
}
