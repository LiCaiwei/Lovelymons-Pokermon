local function is_seed(c)
    return c and SMODS.has_enhancement(c, "m_poke_seed")
end

local function is_flower(c)
    return c and SMODS.has_enhancement(c, "m_poke_flower")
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

local function seedify(n)
    local pool = plain_deck_cards()
    for i = 1, (n or 1) do
        if #pool == 0 then return end
        local idx = math.floor(pseudorandom(pseudoseed("lovely_flabebe_seed" .. i)) * #pool) + 1
        local target = table.remove(pool, idx)
        if target then
            target:set_ability(G.P_CENTERS.m_poke_seed, nil, true)
            target:juice_up(0.5, 0.5)
        end
    end
end

local function count_flowers()
    local n = 0
    for _, c in ipairs((G.playing_cards) or {}) do
        if is_flower(c) then n = n + 1 end
    end
    return n
end

local function mark_seeds(context)
    for _, c in ipairs(context.full_hand or {}) do
        if is_seed(c) then c.lovely_was_seed = true end
    end
end

local function bloom_check(card, context, e, evolve_key, rqmt, self)
    for _, c in ipairs(context.full_hand or {}) do
        if c.lovely_was_seed then
            c.lovely_was_seed = nil
            if is_flower(c) then
                if not context.blueprint then
                    e.flowers = (e.flowers or 0) + 1
                    local interest_gain = e.interest_per or 5
                    e.interest = (e.interest or 0) + interest_gain
                    G.GAME.interest_cap = (G.GAME.interest_cap or 25) + interest_gain
                end
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = localize("lovely_bloom"), colour = G.C.GOLD })
            end
        end
    end
end

local function color_positions(name)
    local info = PokemonSprites and PokemonSprites[name]
    local base = info and info.base
    local pos = base and base.pos
    if pos and not pos.x then return pos end
end

local function apply_color(self, card)
    if not (card and card.ability and card.ability.extra) then return end
    if card.ability.extra.fl_color then return end
    local list = color_positions(self.name)
    if not list then return end
    card.ability.extra.fl_color = math.random(#list)
end

local function set_color_sprite(self, card, front)
    local list = color_positions(self.name)
    if not list then return end
    if not (card and card.ability and card.ability.extra) then return end
    local idx = card.ability.extra.fl_color or 1
    if idx < 1 then idx = 1 end
    if idx > #list then idx = #list end
    if card.children and card.children.center then
        card.children.center:set_sprite_pos({ x = list[idx].x, y = list[idx].y })
    end
end

local function with_color(def)
    def.poke_custom_values_to_keep = { "fl_color" }
    def.set_sprites = function(self, card, front)
        set_color_sprite(self, card, front)
    end
    local orig = def.calculate
    def.calculate = function(self, card, context)
        if context.poke_load then
            apply_color(self, card)
            return
        end
        return orig(self, card, context)
    end
    return def
end

local flabebe = {
    name = "flabebe",
    designer = "Licaiwei",
    config = { extra = { per = 1, gain = 0 }, evo_rqmt = 12 },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
        end
        local e = card.ability.extra
        return { vars = { e.per, e.gain or 0, self.config.evo_rqmt } }
    end,
    rarity = 1,
    cost = 4,
    gen = 6,
    stage = "Basic",
    ptype = "Fairy",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.setting_blind and not context.blueprint then
            seedify(1)
        end
        if context.before and context.cardarea == G.jokers then
            card.lovely_seed_shout = false
            for _, c in ipairs(context.scoring_hand or {}) do
                if is_seed(c) then
                    card.lovely_seed_shout = true
                    if not context.blueprint then
                        card_eval_status_text(card, "extra", nil, nil, nil, {
                            message = localize("lovely_seed_money"),
                            colour = G.C.MONEY,
                        })
                    end
                    break
                end
            end
        end
        if context.individual and context.cardarea == G.play and is_seed(context.other_card) then
            ease_dollars(e.per)
            if not context.blueprint then
                e.gain = (e.gain or 0) + e.per
            end
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_floette",
            e.gain or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    attributes = { "economy", "enhancements", "scaling_evo" },
}

local floette = {
    name = "floette",
    designer = "Licaiwei",
    config = { extra = { per = 1, gain = 0, flowers = 0, interest = 0, interest_per = 5 }, evo_rqmt = 5 },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_flower
        end
        local e = card.ability.extra
        return { vars = { e.per, e.flowers or 0, e.interest or 0, self.config.evo_rqmt } }
    end,
    rarity = 2,
    cost = 6,
    gen = 6,
    stage = "One",
    ptype = "Fairy",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.setting_blind and not context.blueprint then
            seedify(1)
        end
        if context.before and context.cardarea == G.jokers then
            mark_seeds(context)
            card.lovely_seed_shout = false
            for _, c in ipairs(context.scoring_hand or {}) do
                if is_seed(c) then
                    card.lovely_seed_shout = true
                    if not context.blueprint then
                        card_eval_status_text(card, "extra", nil, nil, nil, {
                            message = localize("lovely_seed_money"),
                            colour = G.C.MONEY,
                        })
                    end
                    break
                end
            end
        end
        if context.individual and context.cardarea == G.play and is_seed(context.other_card) then
            ease_dollars(e.per)
            if not context.blueprint then
                e.gain = (e.gain or 0) + e.per
                pokermon.grow_card(context.other_card, 1)
            end
        end
        if context.after and context.cardarea == G.jokers then
            bloom_check(card, context, e, "j_lovely_florges", self.config.evo_rqmt, self)
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_florges",
            e.flowers or 0, self.config.evo_rqmt)
        if evo then
            ret = ret or {}
            if evo.message then ret.message = evo.message end
        end
        return ret
    end,
    remove_from_deck = function(self, card, from_debuff)
        local bonus = card.ability.extra.interest or 0
        if bonus > 0 then
            G.GAME.interest_cap = math.max(25, (G.GAME.interest_cap or 25) - bonus)
        end
    end,
    attributes = { "economy", "enhancements", "scaling_evo" },
}

local florges = {
    name = "florges",
    designer = "Licaiwei",
    config = { extra = { per = 1, gain = 0, flowers = 0, interest = 0, interest_per = 5 } },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_seed
            info_queue[#info_queue + 1] = G.P_CENTERS.m_poke_flower
        end
        local e = card.ability.extra
        return { vars = { e.per, e.interest or 0, count_flowers(), e.interest or 0 } }
    end,
    rarity = "poke_safari",
    cost = 10,
    gen = 6,
    stage = "Two",
    ptype = "Fairy",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local ret
        if context.setting_blind and not context.blueprint then
            seedify(2)
        end
        if context.before and context.cardarea == G.jokers then
            mark_seeds(context)
            card.lovely_seed_shout = false
            for _, c in ipairs(context.scoring_hand or {}) do
                if is_seed(c) then
                    card.lovely_seed_shout = true
                    if not context.blueprint then
                        card_eval_status_text(card, "extra", nil, nil, nil, {
                            message = localize("lovely_seed_money"),
                            colour = G.C.MONEY,
                        })
                    end
                    break
                end
            end
        end
        if context.individual and context.cardarea == G.play and is_seed(context.other_card) then
            ease_dollars(e.per)
            if not context.blueprint then
                e.gain = (e.gain or 0) + e.per
                pokermon.grow_card(context.other_card, 1)
            end
        end
        if context.after and context.cardarea == G.jokers then
            bloom_check(card, context, e, nil, nil, self)
        end
        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            local n = count_flowers()
            if n > 0 then
                ease_dollars(n)
                card_eval_status_text(card, "extra", nil, nil, nil,
                    { message = localize("lovely_bloom"), colour = G.C.MONEY })
            end
        end
        return ret
    end,
    remove_from_deck = function(self, card, from_debuff)
        local bonus = card.ability.extra.interest or 0
        if bonus > 0 then
            G.GAME.interest_cap = math.max(25, (G.GAME.interest_cap or 25) - bonus)
        end
    end,
    attributes = { "economy", "enhancements" },
}

for _, def in ipairs({ flabebe, floette, florges }) do
    with_color(def)
end

return {
    name = "Flabebe Line",
    enabled = true,
    list = { flabebe, floette, florges },
}