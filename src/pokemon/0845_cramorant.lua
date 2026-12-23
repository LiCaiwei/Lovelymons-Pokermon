local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local rows = {Hearts=1, Diamonds=2, Spades=3, Clubs=4}
local priority = {j_poke_pikachu=4, j_poke_gmax_pikachu=4, j_lovely_arrokuda=2, j_poke_arrokuda=2}

local function refresh(card)
    local e = card.ability and card.ability.extra
    local sprite = card.children and card.children.center
    if not sprite or type(e) ~= 'table' then return end
    local pos = {x=0,y=0}
    if e.kind == 1 and e.rank then
        pos = {x=e.rank-2,y=rows[e.suit] or 3}
    elseif e.kind == 2 or e.kind == 4 then
        pos.x = e.kind == 4 and 2 or 1
    end
    sprite:set_sprite_pos(card.lovely_prey_pose or pos)
    return pos
end

local function release(card)
    local e = card.ability.extra
    local held = e.held
    e.spent = nil
    e.kind, e.held, e.rank, e.suit = 0, nil, nil, nil
    refresh(card)
    if not held or G.in_delete_run or (held.bird_owner and held.bird_owner ~= card.sort_id) then return end
    G.E_MANAGER:add_event(Event({func=function()
        local c
        if held.save_fields then
            c = Card(card.T.x, card.T.y, G.CARD_W, G.CARD_H, G.P_CARDS.empty, G.P_CENTERS.c_base)
            c:load(held)
            c.added_to_deck = false
        else
            -- A prey saved by the old version only has key, extra and edition.
            c = create_card("Joker", G.jokers, nil, nil, nil, nil, held.key, "lovely_cramorant")
            for k,v in pairs(held.extra or {}) do c.ability.extra[k] = v end
            if held.edition then c:set_edition(held.edition, true, true) end
        end
        G.GAME.used_jokers[c.config.center.key] = true
        c:add_to_deck()
        G.jokers:emplace(c)
        c:set_cost()
        c:juice_up()
        return true
    end}))
end

local function swallow(card, rank, suit)
    if card.removed or card.area ~= G.jokers or card.debuff or card.config.center.key ~= 'j_lovely_cramorant' then return end
    local e = card.ability.extra
    if (e.kind or 0) ~= 0 then return end
    local victim, best = nil, 0
    for _, j in ipairs(G.jokers.cards) do
        local value = priority[j.config.center.key] or 0
        local used = j.ability.lovely_swallowed_round == G.GAME.round
            and j.ability.lovely_swallowed_id == j.sort_id
        if not used and value > best and not j.gone and not j.getting_sliced and not j.removed then
            victim, best = j, value
        end
    end
    if victim then
        -- Card:load restores sort_id. A newly copied partner has its own turn.
        victim.ability.lovely_swallowed_round = G.GAME.round
        victim.ability.lovely_swallowed_id = victim.sort_id
        e.held = victim:save()
        e.held.bird_owner = card.sort_id
        e.kind = best
        victim:remove()
    elseif rank then
        e.kind, e.rank, e.suit = 1, rank, suit
    else
        return
    end
    refresh(card)
    card_eval_status_text(card, 'extra', nil, nil, nil, {
        message = e.kind == 4 and shout_text("lovely_cramorant_surf", "冲浪！") or shout_text("lovely_cramorant_dive", "潜水！"),
        colour = e.kind == 4 and G.C.MULT or G.C.CHIPS,
        instant = true,
    })
end

local cramorant = {
    name = "cramorant",
    atlas = "jokers", pos = {x=0,y=0}, poke_no_custom_atlas = true,
    designer = "Licaiwei&Hans",
    config = {extra = {kind=0, basic=80, fish=150, fish_mult=15, pika_xmult=3, cash=3}},
    rarity = 3, cost = 7, gen = 8, stage = "Basic", ptype = "Water",
    blueprint_compat = false, perishable_compat = true, eternal_compat = true,
    attributes = {"chips", "mult", "xmult", "economy"},
    loc_vars = function(self, queue, card)
        local e = card.ability.extra
        queue[#queue+1] = {set='Other', key='lovely_cramorant_prey', vars={
            e.pika_xmult or 3, e.cash or 3, e.fish or 150, e.fish_mult or 15, e.basic or 80}}
        return {vars={}}
    end,
    set_sprites = function(self, card) refresh(card) end,
    add_to_deck = function(self, card) refresh(card) end,
    remove_from_deck = function(self, card, from_debuff)
        if not from_debuff and not G.in_delete_run and card.ability.extra.held then release(card) end
    end,
    calculate = function(self, card, ctx)
        if ctx.blueprint or ctx.retrigger_joker then return end
        local e = card.ability.extra
        if ctx.pre_discard and not ctx.hook and (e.kind or 0) == 0 then
            local rank, suit
            for _, c in ipairs(ctx.full_hand or {}) do
                local id = c:get_id()
                if id and id >= 2 and id <= 14 and not SMODS.has_no_rank(c) then
                    rank, suit = id, c.base.suit
                    break
                end
            end
            -- Defer removal until all jokers have finished the discard callback.
            G.E_MANAGER:add_event(Event({func=function()
                swallow(card, rank, suit)
                return true
            end}))
        elseif ctx.joker_main then
            local kind = e.kind or 0
            if kind == 0 or e.spent then return end
            e.spent = true
            -- Keep the prey visible through the call and first score popup.
            local pose
            local result = {}
            result.pre_func = function()
                pose = refresh(card)
                card.lovely_prey_pose = pose
                G.E_MANAGER:add_event(Event({func=function()
                    if card.lovely_prey_pose == pose and not card.removed
                        and card.config.center.key == "j_lovely_cramorant" then
                        card_eval_status_text(card, 'extra', nil, nil, nil,
                            {message=shout_text("lovely_cramorant_missile", "一口导弹！"), colour=G.C.CHIPS, instant=true, delay=0.68})
                    end
                    return true
                end}))
                delay(0.85)
            end
            -- SMODS runs func after the main score, before extra (money/mult).
            result.func = function()
                G.E_MANAGER:add_event(Event({trigger='after', delay=0.12, func=function()
                    if card.lovely_prey_pose ~= pose then return true end
                    card.lovely_prey_pose = nil
                    if not card.removed and card.config.center.key == "j_lovely_cramorant"
                        and card.children and card.children.center then
                        card.children.center:set_sprite_pos({x=0,y=0})
                    end
                    return true
                end}))
            end
            if kind == 4 then
                result.x_mult = e.pika_xmult or 3
                result.extra = {card=card, dollars=e.cash or 3}
            elseif kind == 2 then
                result.chips = e.fish or 150
                result.extra = {card=card, mult=e.fish_mult or 15}
            else
                result.chips = e.basic or 80
            end
            if result.extra then
                result.extra.pre_func = function() delay(0.25) end
            end
            return result
        elseif ctx.after and e.spent then
            release(card)
        elseif (ctx.end_of_round and ctx.main_eval or ctx.setting_blind) and (e.kind or 0) ~= 0 then
            release(card)
        end
    end,
}

return {
    name = "CramorantCard",
    enabled = true,
    list = { cramorant },
    family = {},
}
