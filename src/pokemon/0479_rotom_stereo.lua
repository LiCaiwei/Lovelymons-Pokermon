local ROTOM_KEYS = { "j_poke_rotom", "j_poke_rotomh", "j_poke_rotomw", "j_poke_rotomf", "j_poke_rotomfan", "j_poke_rotomm" }
local STEREO_KEY = "j_lovely_rotomstereo"

local function is_rotom_card(card)
    if not card or not card.config then return false end
    local k = card.config.center_key
    if not k then return false end
    if k == STEREO_KEY then return true end
    for _, v in ipairs(ROTOM_KEYS) do
        if k == v then return true end
    end
    return false
end

local function stereo_ends(cards)
    if not cards or #cards < 2 then return nil end
    local order = {}
    for i, c in ipairs((G.play and G.play.cards) or {}) do order[c] = i end
    local list = {}
    for _, c in ipairs(cards) do list[#list + 1] = c end
    table.sort(list, function(a, b) return (order[a] or 99) < (order[b] or 99) end)
    local first, last = list[1], list[#list]
    if first == last then return nil end
    return first, last
end

local rotomstereo = {
    name = "rotomstereo",
    designer = "Licaiwei",
    artist = "Licaiwei",
    atlas = "jokers",
    poke_no_custom_atlas = true,
    pos = { x = 5, y = 0 },
    config = { extra = { num = 1, dem = 2 } },
    loc_vars = function(self, info_queue, card)
        local num, dem = SMODS.get_probability_vars(card, card.ability.extra.num, card.ability.extra.dem, 'rotomstereo')
        return { vars = { num, dem } }
    end,
    rarity = "poke_safari",
    cost = 7,
    gen = 5,
    stage = "Basic",
    ptype = "Lightning",
    perishable_compat = true,
    blueprint_compat = true,
    eternal_compat = true,
    auto_sticker = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.open_booster and #G.consumeables.cards + (G.GAME.consumeable_buffer or 0) < G.consumeables.config.card_limit then
            if SMODS.pseudorandom_probability(card, 'rotomstereo', e.num, e.dem, 'rotomstereo') then
                G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
                G.E_MANAGER:add_event(Event({
                    trigger = 'before',
                    delay = 0.0,
                    func = function()
                        local c = create_card('poke_item', G.consumeables, nil, nil, nil, nil, nil, 'rotomstereo')
                        c:add_to_deck()
                        G.consumeables:emplace(c)
                        G.GAME.consumeable_buffer = 0
                        return true
                    end
                }))
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = localize("k_plus_tarot"), colour = G.C.PURPLE })
            end
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            G.GAME.lovely_stereo_pair = nil
            local first, last = stereo_ends(context.scoring_hand)
            if first and last and first:get_id() == last:get_id() then
                G.GAME.lovely_stereo_pair = { a = first, b = last, reps = 1 }
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = localize("lovely_resonance"), colour = G.C.MULT })
            end
        end
        if context.repetition and context.cardarea == G.play then
            local p = G.GAME.lovely_stereo_pair
            if p and (context.other_card == p.a or context.other_card == p.b) then
                return { repetitions = p.reps }
            end
        end
        if context.after and context.cardarea == G.jokers then
            G.GAME.lovely_stereo_pair = nil
        end
    end,
    attributes = { "generation", "item", "retrigger" },
}

SMODS.Consumable {
    key = "stereo",
    name = "stereo",
    poke_custom_prefix = "lovely",
    artist = "Licaiwei",
    set = "poke_item",
    poke_multi_item = true,
    atlas = "consumables",
    pos = { x = 5, y = 0 },
    cost = 4,
    can_use = function(self, card)
        if G.jokers.highlighted and #G.jokers.highlighted == 1 then
            local target = G.jokers.highlighted[1]
            return is_rotom_card(target) and target.config.center_key ~= STEREO_KEY
        end
        for _, v in ipairs(G.jokers.cards) do
            if is_rotom_card(v) and v.config.center_key ~= STEREO_KEY then return true end
        end
        return false
    end,
    poke_always_unlocked = true,
    unlocked = true,
    discovered = true,
    in_pool = function(self, args)
        local oven = G.P_CENTERS.c_poke_oven
        return oven and oven.in_pool and oven:in_pool(args) or false
    end,
    use = function(self, card, area, copier)
        pokermon.set_spoon_item(card)
        local target
        if G.jokers.highlighted and #G.jokers.highlighted == 1 then
            local picked = G.jokers.highlighted[1]
            if is_rotom_card(picked) and picked.config.center_key ~= STEREO_KEY then
                target = picked
            end
        end
        if not target then
            for _, v in ipairs(G.jokers.cards) do
                if is_rotom_card(v) and v.config.center_key ~= STEREO_KEY then
                    target = v
                    break
                end
            end
        end
        if target then
            pokermon.change_form(target, STEREO_KEY, nil, nil)
        end
        if G.GAME.blind and G.GAME.blind.in_blind then
            G.GAME.lovely_stereo_pending = (G.GAME.lovely_stereo_pending or 0) + 1
            card_eval_status_text(card, 'extra', nil, nil, nil,
                { message = localize("lovely_resonance"), colour = G.C.MULT })
        end
    end,
}

if SMODS.score_card and not _G.lovely_stereo_hook then
    _G.lovely_stereo_hook = true
    local orig_score_card = SMODS.score_card
    SMODS.score_card = function(card, context)
        if G.GAME and (G.GAME.lovely_stereo_pending or 0) > 0
            and context and context.main_scoring and G.play then
            if G.GAME.lovely_stereo_play ~= G.GAME.hands_played then
                G.GAME.lovely_stereo_play = G.GAME.hands_played
                G.GAME.lovely_stereo_pending = G.GAME.lovely_stereo_pending - 1
                local a, b = stereo_ends(context.scoring_hand)
                G.GAME.lovely_stereo_targets = (a and b) and { a, b } or nil
            end
            local targets = G.GAME.lovely_stereo_targets
            if targets and (targets[1] == card or targets[2] == card) then
                local old = card.ability.perma_repetitions
                card.ability.perma_repetitions = (old or 0) + 1
                local ok, err = pcall(orig_score_card, card, context)
                card.ability.perma_repetitions = old
                if not ok then error(err) end
                return
            end
        end
        return orig_score_card(card, context)
    end
end

return {
    name = "RotomStereo",
    enabled = true,
    list = { rotomstereo },
}
