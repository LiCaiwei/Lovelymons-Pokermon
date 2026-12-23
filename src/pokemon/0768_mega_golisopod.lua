local function grow_hand(self, card, from_debuff)
    G.hand:change_size(1)
end

local function shrink_hand(self, card, from_debuff)
    G.hand:change_size(-1)
end

function _G.lovely_golisopod_discard5()
    if not G.jokers then return end
    for _, j in ipairs(G.jokers.cards) do
        local k = j.config and j.config.center and j.config.center.key
        if k == "j_lovely_mega_golisopod" then
            j.ability.extra.extra_first = true
            if j.debuff then j:set_debuff(false) end
            j:juice_up(0.5, 0.5)
            card_eval_status_text(j, 'extra', nil, nil, nil, { message = localize("lovely_absorb_call"), colour = G.C.RED })
        end
    end
end

if not _G.__lovely_golisopod_hook and G and G.FUNCS and G.FUNCS.discard_cards_from_highlighted then
    _G.__lovely_golisopod_hook = true
    local orig_discard = G.FUNCS.discard_cards_from_highlighted
    G.FUNCS.discard_cards_from_highlighted = function(e, hook)
        local n = (G.hand and #G.hand.highlighted) or 0
        if n == 5 then _G.lovely_golisopod_discard5() end
        return orig_discard(e, hook)
    end
end

local mega_golisopod = {
    name = "mega_golisopod",
    dependencies = { "NachosPokermonDip" },
    designer = "Licaiwei&Hans",
    config = { extra = { h_size = 1, x_mult = 4, extra_first = false } },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.h_size, e.x_mult } }
    end,
    rarity = "poke_mega",
    cost = 12,
    gen = 7,
    stage = "Mega",
    ptype = "Grass",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers and not context.blueprint
            and (G.GAME.current_round.hands_played == 0 or e.extra_first) then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_first_impression"), colour = G.C.RED })
        end
        if context.joker_main
            and (G.GAME.current_round.hands_played == 0 or e.extra_first) then
            e.extra_first = false
            G.E_MANAGER:add_event(Event({
                trigger = 'after', delay = 0.25,
                func = function()
                    if card and card.ability then card:set_debuff(true) end
                    return true
                end
            }))
            return { x_mult = e.x_mult }
        end
        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            e.extra_first = false
            if card.debuff then card:set_debuff(false) end
        end
    end,
    add_to_deck = grow_hand,
    remove_from_deck = shrink_hand,
    attributes = { "hand_size", "xmult", "debuff" },
}

return {
    name = "Mega Golisopod",
    enabled = true,
    list = { mega_golisopod },
}
