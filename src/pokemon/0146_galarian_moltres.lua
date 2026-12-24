local function pick_sprite(list)
    if PokemonSprites then
        for _, n in ipairs(list) do
            if PokemonSprites[n] then return n end
        end
    end
    return list[1]
end

local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local destroy_marks = {}
local pending_level_hand = nil
local pending_level_count = 0

local function scoring_cards(cards)
    local evaluated = evaluate_poker_hand(cards)
    if not evaluated then return nil, {} end
    for _, hand_name in ipairs(G.handlist) do
        local group = evaluated[hand_name]
        if group and next(group) then
            local result = {}
            for _, c in ipairs(group[1] or {}) do
                result[c] = true
            end
            return hand_name, result
        end
    end
    return nil, {}
end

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

local galarian_moltres = {
    name = "galarian_moltres",
    pokermon_sprite = pick_sprite({ "galarian_moltres", "moltres" }),
    designer = "Licaiwei&Hans",
    config = { extra = {} },
    rarity = 4,
    cost = 20,
    gen = 8,
    stage = "Legendary",
    ptype = "Dark",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "discard", "destroy_card", "hand_type" },
    loc_vars = function(self, info_queue, center)
        return { vars = {} }
    end,
    calculate = function(self, card, context)
        if context.pre_discard and not context.blueprint and not context.retrigger_joker
            and context.full_hand and #context.full_hand > 0
            and (G.GAME.current_round.discards_used or 0) == 0 then
            local hand_name, scoring = scoring_cards(context.full_hand)
            destroy_marks = {}
            local count = 0
            for _, c in ipairs(context.full_hand) do
                if c and not scoring[c] and not (c.ability and c.ability.return_to_hand) then
                    destroy_marks[c] = true
                    count = count + 1
                end
            end
            if count > 0 and hand_name and G.GAME.hands[hand_name] then
                -- Announce first. The cards are destroyed in context.discard;
                -- the hand level is applied only after the last marked card is gone.
                pending_level_hand = hand_name
                pending_level_count = count
                card_eval_status_text(card, 'extra', nil, nil, nil, {
                    message = shout_text("lovely_galarian_moltres_ex", "怒火中烧！"),
                    colour = G.C.DARK_EDITION,
                })
            end
        end

        if context.discard and not context.blueprint and context.other_card
            and destroy_marks[context.other_card] then
            destroy_marks[context.other_card] = nil
            if not next(destroy_marks) and pending_level_hand and G.GAME.hands[pending_level_hand] then
                level_up_hand(card, pending_level_hand, false, pending_level_count)
                pending_level_hand = nil
                pending_level_count = 0
            end
            if G.E_MANAGER then
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.35,
                    blocking = false,
                    blockable = false,
                    func = function()
                        tidy_hand()
                        return true
                    end,
                }))
            end
            return { remove = true }
        end

        if context.first_hand_drawn and not context.blueprint then
            local eval = function()
                return (G.GAME.current_round.discards_used or 0) <= 0 and not G.RESET_JIGGLES
            end
            juice_card_until(card, eval, true)
        end
    end,
}

return {
    name = "GalarianMoltresCard",
    enabled = true,
    list = { galarian_moltres },
    family = {},
}
