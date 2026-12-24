local function is_flower(c)
    return c and SMODS.has_enhancement(c, "m_poke_flower")
end

local function flower_bypass()
    for _, j in ipairs((G.jokers and G.jokers.cards) or {}) do
        local k = j.config and j.config.center and j.config.center.key
        if k == "j_lovely_floette_eternal" or k == "j_lovely_mega_floette" then return true end
    end
    return false
end

if not _G.__lovely_flower_suit_hook and pokermon and pokermon.suit_check then
    _G.__lovely_flower_suit_hook = true
    local orig_suit_check = pokermon.suit_check
    pokermon.suit_check = function(cards, n, ...)
        if cards and flower_bypass() then
            for _, c in ipairs(cards) do
                if is_flower(c) then return true end
            end
        end
        return orig_suit_check(cards, n, ...)
    end
end

local function plain_deck_cards()
    local list = {}
    for _, c in ipairs((G.playing_cards) or {}) do
        if c and c.config and c.config.center and c.config.center.key == 'c_base' then
            list[#list + 1] = c
        end
    end
    return list
end

local function flowerify(n)
    local pool = plain_deck_cards()
    for i = 1, (n or 1) do
        if #pool == 0 then return end
        local idx = math.floor(pseudorandom(pseudoseed("lovely_flower_make" .. i)) * #pool) + 1
        local target = table.remove(pool, idx)
        if target then
            target:set_ability(G.P_CENTERS.m_poke_flower, nil, true)
            target:juice_up(0.5, 0.5)
        end
    end
end

local function pick_plain_hand_card()
    local pool = {}
    for _, c in ipairs((G.hand and G.hand.cards) or {}) do
        if not is_flower(c) then pool[#pool + 1] = c end
    end
    if #pool == 0 then return nil end
    return pool[math.floor(pseudorandom(pseudoseed("lovely_flower_burn")) * #pool) + 1]
end

local pending = setmetatable({}, { __mode = "k" })

local function tidy_hand()
    if not G.hand or not G.hand.cards then return end
    local keep, dropped = {}, false
    for _, c in ipairs(G.hand.cards) do
        if c and not (c.removed or c.destroyed or c.shattered or c.gone) then
            keep[#keep + 1] = c
        else
            dropped = true
        end
    end
    if not dropped then return end
    G.hand.cards = keep
    G.hand:align_cards()
    if G.hand.config then G.hand.config.highlighted = nil end
end

local function queue_destroy(card)
    if card and not card.gone then pending[card] = true end
end

local function flush_destroy()
    local list = {}
    for c in pairs(pending) do
        pending[c] = nil
        if c and not c.gone and c.area == G.hand then list[#list + 1] = c end
    end
    if #list > 0 then SMODS.destroy_cards(list, nil, true) end
    if G.E_MANAGER then
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.4,
            blocking = false,
            blockable = false,
            func = function()
                tidy_hand()
                return true
            end,
        }))
    end
end

local floette_eternal = {
    name = "floette_eternal",
    designer = "Licaiwei",
    config = { extra = { x_mult = 1, per = 0.5 } },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_flower
        end
        local e = card.ability.extra
        return { vars = { e.per, e.x_mult or 1 } }
    end,
    rarity = 4,
    cost = 20,
    gen = 6,
    stage = "Legendary",
    ptype = "Fairy",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.setting_blind and not context.blueprint then
            flowerify(2)
        end
        if context.individual and context.cardarea == G.play and is_flower(context.other_card) then
            if not context.blueprint then
                local target = pick_plain_hand_card()
                if target then
                    queue_destroy(target)
                end
                e.x_mult = (e.x_mult or 1) + e.per
                G.GAME.lovely_floette_eternal_xmult = e.x_mult
            end
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_light_of_ruin"), colour = G.C.GOLD })
        end
        if (context.after and context.cardarea == G.jokers) or context.end_of_round then
            flush_destroy()
        end
        if context.joker_main and not context.blueprint then
            if (e.x_mult or 1) > 1 then ret = { xmult = e.x_mult } end
        end
        return ret
    end,
    poke_custom_values_to_keep = { "x_mult" },
    attributes = { "xmult", "enhancements", "destroy", "scaling" },
}

local mega_floette = {
    name = "mega_floette",
    designer = "Licaiwei",
    config = { extra = { x_mult = 1, inherited = false } },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_flower
        end
        local e = card.ability.extra
        return { vars = { e.x_mult or 1 } }
    end,
    rarity = "poke_mega",
    cost = 12,
    gen = 6,
    stage = "Mega",
    ptype = "Fairy",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if not e.inherited then
            e.inherited = true
            local before = G.GAME.lovely_floette_eternal_xmult
            if before and before > (e.x_mult or 1) then e.x_mult = before end
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint
            and not context.retrigger_joker then
            local played = G.play and G.play.cards
            if G.GAME.current_round.hands_played == 0 and played and #played == 1
                and is_flower(played[1]) and card.lovely_floette_round ~= G.GAME.round then
                card.lovely_floette_round = G.GAME.round
                G.GAME.lovely_mega_floette_rep = nil
                local flowers, others = 0, 0
                local victims = {}
                for _, c in ipairs((G.hand and G.hand.cards) or {}) do
                    if c ~= played[1] then
                        victims[#victims + 1] = c
                        if is_flower(c) then flowers = flowers + 1 else others = others + 1 end
                    end
                end
                local reps = others + flowers * 2
                if #victims > 0 then
                    for _, c in ipairs(victims) do queue_destroy(c) end
                    if reps > 0 then
                        G.GAME.lovely_mega_floette_rep = { card = played[1], reps = reps }
                    end
                end
            end
        end
        if context.repetition and context.cardarea == G.play then
            local info = G.GAME.lovely_mega_floette_rep
            if info and info.card == context.other_card then
                return { repetitions = info.reps }
            end
        end
        if (context.after and context.cardarea == G.jokers) or context.end_of_round then
            G.GAME.lovely_mega_floette_rep = nil
            flush_destroy()
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_light_of_ruin"), colour = G.C.GOLD })
        end
        if context.joker_main and not context.blueprint then
            if (e.x_mult or 1) > 1 then return { xmult = e.x_mult } end
        end
    end,
    poke_custom_values_to_keep = { "x_mult" },
    attributes = { "xmult", "enhancements", "destroy", "retrigger" },
}

return {
    name = "Eternal Floette",
    enabled = true,
    list = { floette_eternal, mega_floette },
}