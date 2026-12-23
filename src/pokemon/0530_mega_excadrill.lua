local function is_stone(c)
    return c and SMODS.has_enhancement(c, "m_stone")
end

local mega_excadrill = {
    name = "mega_excadrill",
    designer = "Licaiwei",
    config = { extra = { per = 0.2 } },
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = { set = 'Other', key = 'exdril_treasure' }
        local deficit = math.max(0, (G.GAME.starting_deck_size or 0) - #(G.playing_cards or {}))
        return { vars = { card.ability.extra.per, deficit, 1 + deficit * card.ability.extra.per } }
    end,
    rarity = "poke_mega",
    cost = 12,
    gen = 5,
    stage = "Mega",
    ptype = "Earth",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.joker_main then
            local deficit = math.max(0, (G.GAME.starting_deck_size or 0) - #(G.playing_cards or {}))
            local x = math.max(1, 1 + deficit * e.per)
            ret = { xmult = x }
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local stones = {}
            for _, c in ipairs((G.play and G.play.cards) or context.full_hand or {}) do
                if is_stone(c) then stones[#stones + 1] = c end
            end
            if #stones > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = localize("lovely_treasure"), colour = G.C.MONEY })
            end
        end
        if context.after and context.cardarea == G.jokers and not context.blueprint then
            local stones = {}
            for _, c in ipairs((G.play and G.play.cards) or {}) do
                if is_stone(c) then stones[#stones + 1] = c end
            end
            if #stones > 0 then
                for _ = 1, #stones do
                    pokermon.create_treasure(card, 'excadril', true)
                end
                SMODS.destroy_cards(stones, nil, true)
            end
        end
        return ret
    end,
    attributes = { "xmult", "destroy", "generation", "full_deck" },
}

return {
    name = "Mega Excadrill",
    enabled = true,
    list = { mega_excadrill },
}