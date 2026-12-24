local function deck_key()
    local back = G.GAME and G.GAME.selected_back
    local center = back and back.effect and back.effect.center
    return center and center.key or nil
end

local function sleeve_key()
    return G.GAME and G.GAME.selected_sleeve or nil
end

local function rocket_active()
    return G.GAME and (deck_key() == "b_lovely_rocket" or sleeve_key() == "sleeve_lovely_rocket")
end

local function rocket_combo()
    return deck_key() == "b_lovely_rocket" and sleeve_key() == "sleeve_lovely_rocket"
end

local function distortion_active()
    return G.GAME and (deck_key() == "b_lovely_distortion" or sleeve_key() == "sleeve_lovely_distortion")
end

local function is_pokemon(card)
    local center = card and card.config and card.config.center
    if not center then return false end
    return center.ptype ~= nil or center.stage ~= nil
end

local function enhance_pool()
    local pool = {}
    if not (G and G.P_CENTER_POOLS and G.P_CENTER_POOLS.Enhanced and G.P_CENTERS) then return pool end
    for _, center in ipairs(G.P_CENTER_POOLS.Enhanced) do
        local key = center and center.key
        if key and key:sub(1, 2) == "m_" and key ~= "m_base" and center.set == "Enhanced" then
            local add = true
            if center.in_pool == false then add = false end
            if center.unlocked == false then add = false end
            if center.weight and center.weight <= 0 then add = false end
            if G.GAME and G.GAME.banned_keys and G.GAME.banned_keys[key] then add = false end
            if add and center.no_pool_flag and G.GAME and G.GAME.pool_flags and G.GAME.pool_flags[center.no_pool_flag] then add = false end
            if add and center.yes_pool_flag and not (G.GAME and G.GAME.pool_flags and G.GAME.pool_flags[center.yes_pool_flag]) then add = false end
            if add and center.enhancement_gate then
                add = false
                for _, card in ipairs((G and G.playing_cards) or {}) do
                    if SMODS.has_enhancement(card, center.enhancement_gate) then
                        add = true
                        break
                    end
                end
            end
            if add and type(center.in_pool) == "function" then
                local ok, res = pcall(function()
                    return center:in_pool({ source = "Enhanced" })
                end)
                if not ok or not res then add = false end
            end
            if add then pool[#pool + 1] = key end
        end
    end
    table.sort(pool)
    return pool
end

local function has_real_enhancement(card)
    local center = card and card.config and card.config.center
    local key = center and center.key
    return type(key) == "string" and key:sub(1, 2) == "m_" and key ~= "m_base"
end

local function apply_random_enhancement(card, pool, seed)
    if not (card and card.set_ability and #pool > 0) then return end
    local key = pseudorandom_element(pool, pseudoseed(seed))
    if key and G.P_CENTERS[key] then
        card:set_ability(G.P_CENTERS[key], nil, true)
    end
end

local function enhance_all_cards(tag)
    if not (G and G.playing_cards) then return end
    local pool = enhance_pool()
    if #pool == 0 then return end
    for i, card in ipairs(G.playing_cards) do
        apply_random_enhancement(card, pool, "lovely_zero_start_" .. tostring(tag) .. "_" .. tostring(i))
    end
    if G.deck and G.deck.sort then G.deck:sort() end
end

local function reroll_enhancements(tag)
    if not (G and G.playing_cards) then return end
    local pool = enhance_pool()
    if #pool == 0 then return end
    local keep = deck_key() == "b_lovely_zero" and sleeve_key() == "sleeve_lovely_zero"
    for i, card in ipairs(G.playing_cards) do
        if has_real_enhancement(card) then
            local protected = keep and (card.edition or card.seal)
            if not protected then
                apply_random_enhancement(card, pool, "lovely_zero_boss_" .. tostring(tag) .. "_" .. tostring(i))
            end
        end
    end
    if G.deck and G.deck.sort then G.deck:sort() end
end

local function sync_hand_size()
    if not (G and G.GAME and G.hand and G.jokers) then return end
    local count = 0
    if deck_key() == "b_lovely_distortion" and sleeve_key() == "sleeve_lovely_distortion" then
        for _, card in ipairs(G.jokers.cards or {}) do
            if is_pokemon(card) and card.edition and card.edition.negative and card.dissolve == nil then
                count = count + 1
            end
        end
    end
    count = math.min(count, 4)
    local current = G.GAME.lovely_sleeve_hand or 0
    if count ~= current then
        G.GAME.lovely_sleeve_hand = count
        G.hand:change_size(count - current)
    end
end

local function schedule_sync(delay)
    if sleeve_key() ~= "sleeve_lovely_distortion" then return end
    if not (G and G.E_MANAGER) then return end
    G.E_MANAGER:add_event(Event {
        trigger = "after",
        delay = delay or 0,
        func = function()
            if G.GAME and sleeve_key() == "sleeve_lovely_distortion" then
                local ok, err = pcall(sync_hand_size)
                if not ok then print("[Lovemon] sleeve sync error: " .. tostring(err)) end
            end
            return true
        end,
    })
end

local function apply_distortion_negative(card)
    if not (card and card.set_edition) then return end
    if card.edition and card.edition.negative then
        schedule_sync(0)
        return
    end
    local ok, err = pcall(function()
        card:set_edition({ negative = true }, true, true)
    end)
    if not ok then
        print("[Lovemon] distortion edition error: " .. tostring(err))
    else
        if card.edition and card.edition.negative and card.ability then
            card.ability.lovely_distortion_negative = true
            card:set_cost()
        end
        card_eval_status_text(card, "extra", nil, nil, nil,
            { message = localize("lovely_distortion_buy"), colour = G.C.DARK_EDITION })
    end
    schedule_sync(0)
end

local function queue_distortion_negative(card, ante)
    if not (card and G.E_MANAGER) or card.lovely_distortion_pending then return end
    if card.edition and card.edition.negative then return end
    card.lovely_distortion_pending = true
    G.E_MANAGER:add_event(Event({
        trigger = "after",
        delay = 0.25,
        blocking = false,
        blockable = false,
        func = function()
            card.lovely_distortion_pending = nil
            if not (G.GAME and G.jokers and card.area == G.jokers) then return true end
            if G.GAME.lovely_distortion_ante == ante then return true end
            apply_distortion_negative(card)
            if card.edition and card.edition.negative then
                G.GAME.lovely_distortion_ante = ante
            end
            return true
        end,
    }))
end

local function give_strange_ball()
    if not (G and G.consumeables and G.P_CENTERS["c_lovely_strangeball"]) then return end
    local area = G.consumeables
    local limit = area.config and area.config.card_limit or 0
    if #(area.cards or {}) >= limit then return end
    local ok, err = pcall(function()
        local card = SMODS.create_card { key = "c_lovely_strangeball", area = area }
        if not card then return end
        card:add_to_deck()
        area:emplace(card)
    end)
    if not ok then print("[Lovemon] strange ball error: " .. tostring(err)) end
end

local function start_hisui_effect()
    if not G.GAME or G.GAME.lovely_hisui_started then return end
    G.GAME.lovely_hisui_started = true
    if not G.E_MANAGER then return end
    G.E_MANAGER:add_event(Event {
        trigger = "after",
        delay = 0.4,
        func = function()
            local ok, err = pcall(give_strange_ball)
            if not ok then print("[Lovemon] hisui start error: " .. tostring(err)) end
            return true
        end,
    })
end

local function mark_free_pokemon(card)
    if not (card and card.ability) then return end
    if not rocket_active() then return end
    if not is_pokemon(card) then return end
    card.ability.lovely_free = true
    card.cost = 0
    card.sell_cost = 0
    card.sell_cost_label = 0
end

local function is_rocket_free_pokemon(card)
    return rocket_active()
        and is_pokemon(card)
        and card.ability
        and card.ability.lovely_free == true
end

local function rocket_adjust_sell_cost(card)
    if not is_rocket_free_pokemon(card) then return end
    local base_sell = math.max(1, math.floor((card.cost or 0) / 2))
    local sell_cost = (card.sell_cost or 0) - base_sell
    if sell_cost < 0 then sell_cost = 0 end
    card.sell_cost = sell_cost
    card.sell_cost_label = card.facing == "back" and "?" or sell_cost
end

local function install_rocket_drain_hook()
    if _G.__lovely_rocket_drain_hook then return end
    if not (pokermon and type(pokermon.drain_value) == "function") then return end
    _G.__lovely_rocket_drain_hook = true
    local drain_ref = pokermon.drain_value
    pokermon.drain_value = function(drainer, target, amount, one_way, ...)
        if is_rocket_free_pokemon(target) then
            local drainable = math.max(0, tonumber(target.sell_cost) or 0)
            if drainable > 0 then
                target.sell_cost = drainable + 1
                drain_ref(drainer, target, amount, one_way, ...)
                if target.set_cost then target:set_cost() end
                return
            end
        end
        return drain_ref(drainer, target, amount, one_way, ...)
    end
end

install_rocket_drain_hook()

local function free_shop_pokemon()
    if not (G and G.shop_jokers) then return end
    for _, card in ipairs(G.shop_jokers.cards or {}) do
        local ok, err = pcall(mark_free_pokemon, card)
        if not ok then print("[Lovemon] rocket shop error: " .. tostring(err)) end
    end
end

local function schedule_rocket_shop_mark()
    if not G.E_MANAGER then return end
    G.E_MANAGER:add_event(Event {
        trigger = "after",
        delay = 0.5,
        func = function()
            local ok, err = pcall(free_shop_pokemon)
            if not ok then print("[Lovemon] rocket apply error: " .. tostring(err)) end
            return true
        end,
    })
end

local function transfer_energy(card)
    if not (pokermon and pokermon.energy and pokermon.energy.modify) then return end
    local total = pokermon.energy.get_total_energy(card) or 0
    local half = math.floor(total / 2)
    if half <= 0 then return end
    local targets = {}
    for _, other in ipairs((G.jokers and G.jokers.cards) or {}) do
        if other ~= card and is_pokemon(other) and other.ability
            and pokermon.energy.is_energizable and pokermon.energy.is_energizable(other) then
            targets[#targets + 1] = other
        end
    end
    if #targets == 0 then return end
    local target = pseudorandom_element(targets, pseudoseed("lovely_rocket_" .. tostring(card.sort_id or 0) .. tostring(G.GAME.round or 0)))
    if not target then return end
    local center = target.config and target.config.center
    local etype = (center and center.ptype) or (pokermon.get_type and pokermon.get_type(target)) or "Colorless"
    local amount = half
    local unlimited = (pokermon_config and pokermon_config.unlimited_energy) or (center and center.no_energy_limit)
    if not unlimited then
        local max_energy = (pokermon.energy.max or 3) + (G.GAME.poke_energy_plus or 0)
        if type(target.ability.extra) == "table" and target.ability.extra.e_limit_up then
            max_energy = max_energy + target.ability.extra.e_limit_up
        end
        local cur = pokermon.energy.get_total_energy(target) or 0
        amount = math.min(amount, math.max(max_energy - cur, 0))
    end
    if amount <= 0 then return end
    pokermon.energy.modify(target, etype, amount, false)
    card_eval_status_text(target, "extra", nil, nil, nil,
        { message = localize("lovely_rocket_energy"), colour = G.C.PURPLE })
end

local function zero_quest_ban_active()
    return deck_key() == "b_lovely_zero" or sleeve_key() == "sleeve_lovely_zero"
end

local previous_attention = attention_text
function attention_text(args, ...)
    if G.GAME and zero_quest_ban_active() and args and args.text then
        local msg = args.text
        if msg == localize("kitikami_ogre_next") or msg == "熔岩山深处传来了动静"
            or msg == "火山淬炼出一件又一件" or msg == "快跑！这火山是活的" then return end
    end
    return previous_attention(args, ...)
end

SMODS.Back {
    key = "zero",
    atlas = "backs",
    pos = { x = 1, y = 0 },
    unlocked = true,
    discovered = true,
    config = {},
    apply = function(self)
        if not G.GAME or G.GAME.lovely_zero_started then return end
        G.GAME.lovely_zero_started = true
        if not G.E_MANAGER then return end
        G.E_MANAGER:add_event(Event {
            trigger = "immediate",
            func = function()
                local ok, err = pcall(enhance_all_cards, "start")
                if not ok then print("[Lovemon] zero start error: " .. tostring(err)) end
                return true
            end,
        })
    end,
}

SMODS.Back {
    key = "distortion",
    atlas = "backs",
    pos = { x = 2, y = 0 },
    unlocked = true,
    discovered = true,
    config = { joker_slot = -4 },
}

SMODS.Back {
    key = "rocket",
    atlas = "backs",
    pos = { x = 3, y = 0 },
    unlocked = true,
    discovered = true,
    config = {},
    apply = function(self)
        schedule_rocket_shop_mark()
    end,
}

SMODS.Back {
    key = "hisui",
    atlas = "backs",
    pos = { x = 4, y = 0 },
    unlocked = true,
    discovered = true,
    config = {},
    apply = function(self)
        start_hisui_effect()
    end,
}

if CardSleeves and CardSleeves.Sleeve then
    CardSleeves.Sleeve {
        key = "zero",
        atlas = "sleeves",
        pos = { x = 1, y = 0 },
        config = {},
        unlocked = true,
        discovered = true,
        loc_vars = function(self)
            if self.get_current_deck_key and self.get_current_deck_key() == "b_lovely_zero" then
                return { key = "sleeve_lovely_zero_combo" }
            end
            return { key = self.key }
        end,
        apply = function(self)
            if not G.GAME or G.GAME.lovely_zero_started then return end
            G.GAME.lovely_zero_started = true
            if not G.E_MANAGER then return end
            G.E_MANAGER:add_event(Event {
                trigger = "immediate",
                func = function()
                    local ok, err = pcall(enhance_all_cards, "start")
                    if not ok then print("[Lovemon] zero sleeve start error: " .. tostring(err)) end
                    return true
                end,
            })
        end,
    }

    CardSleeves.Sleeve {
        key = "distortion",
        atlas = "sleeves",
        pos = { x = 2, y = 0 },
        config = {},
        unlocked = true,
        discovered = true,
        loc_vars = function(self)
            if self.get_current_deck_key and self.get_current_deck_key() == "b_lovely_distortion" then
                return { key = "sleeve_lovely_distortion_combo" }
            end
            return { key = self.key }
        end,
        apply = function(self)
            if deck_key() ~= "b_lovely_distortion" and G.GAME and G.GAME.starting_params then
                G.GAME.starting_params.joker_slots = G.GAME.starting_params.joker_slots - 4
            end
            schedule_sync(0.2)
        end,
    }

    CardSleeves.Sleeve {
        key = "rocket",
        atlas = "sleeves",
        pos = { x = 3, y = 0 },
        config = {},
        unlocked = true,
        discovered = true,
        loc_vars = function(self)
            if self.get_current_deck_key and self.get_current_deck_key() == "b_lovely_rocket" then
                return { key = "sleeve_lovely_rocket_combo" }
            end
            return { key = self.key }
        end,
        apply = function(self)
            schedule_rocket_shop_mark()
        end,
    }

    CardSleeves.Sleeve {
        key = "hisui",
        atlas = "sleeves",
        pos = { x = 4, y = 0 },
        config = {},
        unlocked = true,
        discovered = true,
        loc_vars = function(self)
            if self.get_current_deck_key and self.get_current_deck_key() == "b_lovely_hisui" then
                return { key = "sleeve_lovely_hisui_combo" }
            end
            return { key = self.key }
        end,
        apply = function(self)
            start_hisui_effect()
        end,
    }
end

if not _G.__lovely_decks_hook then
    _G.__lovely_decks_hook = true

    local add_to_deck_ref = Card.add_to_deck
    function Card:add_to_deck(...)
        local ret = add_to_deck_ref(self, ...)
        if G.GAME then
            if sleeve_key() == "sleeve_lovely_distortion" then
                schedule_sync(0)
            end
        end
        return ret
    end

    local start_dissolve_ref = Card.start_dissolve
    function Card:start_dissolve(...)
        local ret = start_dissolve_ref(self, ...)
        if G.GAME and sleeve_key() == "sleeve_lovely_distortion" then
            schedule_sync(0)
        end
        return ret
    end

    local remove_ref = Card.remove
    function Card:remove(...)
        local ret = remove_ref(self, ...)
        if G.GAME and sleeve_key() == "sleeve_lovely_distortion" then
            schedule_sync(0)
        end
        return ret
    end

    local set_cost_ref = Card.set_cost
    function Card:set_cost()
        local neutral_edition = nil
        if G.GAME and self.ability and self.ability.lovely_distortion_negative then
            if self.edition and self.edition.negative
                and distortion_active() then
                neutral_edition = self.edition
                self.edition = nil
            elseif not (self.edition and self.edition.negative) then
                self.ability.lovely_distortion_negative = nil
            end
        end
        local ret = set_cost_ref(self)
        if neutral_edition then self.edition = neutral_edition end
        if is_rocket_free_pokemon(self) then
            install_rocket_drain_hook()
            rocket_adjust_sell_cost(self)
            self.cost = 0
        end
        return ret
    end

    local sell_card_ref = Card.sell_card
    function Card:sell_card()
        if G.GAME and is_pokemon(self) then
            if distortion_active()
                and self.ability and self.ability.lovely_distortion_negative
                and self.set_cost then
                self:set_cost()
            end
            if is_rocket_free_pokemon(self) and self.set_cost then
                self:set_cost()
            end
            if rocket_combo() then
                local ok, err = pcall(transfer_energy, self)
                if not ok then print("[Lovemon] rocket combo sell error: " .. tostring(err)) end
            end
        end
        local ret = sell_card_ref(self)
        if G.GAME and sleeve_key() == "sleeve_lovely_distortion" then
            schedule_sync(0)
        end
        return ret
    end

    if G.FUNCS and type(G.FUNCS.check_for_buy_space) == "function" then
        local buy_space_ref = G.FUNCS.check_for_buy_space
        G.FUNCS.check_for_buy_space = function(card)
            if G.GAME and distortion_active() and is_pokemon(card)
                and G.GAME.lovely_distortion_ante ~= G.GAME.round_resets.ante then
                return true
            end
            return buy_space_ref(card)
        end
    end

    if type(create_card_for_shop) == "function" then
        local shop_ref = create_card_for_shop
        function create_card_for_shop(area)
            local card = shop_ref(area)
            if rocket_active() then
                local ok, err = pcall(mark_free_pokemon, card)
                if not ok then print("[Lovemon] rocket shop error: " .. tostring(err)) end
            end
            return card
        end
    end

    if type(end_round) == "function" then
        local end_round_ref = end_round
        function end_round(...)
            if rocket_active() then
                install_rocket_drain_hook()
            end
            local ret = end_round_ref(...)
            if G.GAME and G.GAME.blind then
                local blind_key = tostring(G.GAME.round)
                local is_boss = G.GAME.blind.boss
                local chips = G.GAME.chips or 0
                local target = G.GAME.blind.chips or 0
                local won = chips - target >= 0
                local deck = deck_key()
                local zero_sleeve = sleeve_key() == "sleeve_lovely_zero"
                if (deck == "b_lovely_zero" or zero_sleeve) and is_boss and won
                    and G.GAME.lovely_zero_boss_blind ~= blind_key then
                    G.GAME.lovely_zero_boss_blind = blind_key
                    G.E_MANAGER:add_event(Event {
                        trigger = "after",
                        delay = 0.6,
                        func = function()
                            local ok, err = pcall(reroll_enhancements, "boss_" .. blind_key)
                            if not ok then print("[Lovemon] zero boss error: " .. tostring(err)) end
                            return true
                        end,
                    })
                end
                if deck == "b_lovely_hisui" and sleeve_key() == "sleeve_lovely_hisui"
                    and is_boss and won
                    and G.GAME.lovely_hisui_boss_blind ~= blind_key then
                    G.GAME.lovely_hisui_boss_blind = blind_key
                    if G.E_MANAGER then
                        G.E_MANAGER:add_event(Event {
                            trigger = "after",
                            delay = 0.2,
                            func = function()
                                local ok, err = pcall(give_strange_ball)
                                if not ok then print("[Lovemon] hisui boss error: " .. tostring(err)) end
                                return true
                            end,
                        })
                    end
                end
                if rocket_active()
                    and G.GAME.lovely_rocket_blind ~= blind_key then
                    G.GAME.lovely_rocket_blind = blind_key
                    ease_dollars(-3)
                end
            end
            return ret
        end
    end

    local calculate = SMODS.calculate_context
    SMODS.calculate_context = function(ctx, ...)
        if G.GAME and ctx and ctx.buying_card and distortion_active()
            and is_pokemon(ctx.card) and G.GAME.lovely_distortion_ante ~= G.GAME.round_resets.ante then
            local ante = G.GAME.round_resets.ante
            if ctx.card.edition and ctx.card.edition.negative then
                G.GAME.lovely_distortion_ante = ante
            else
                queue_distortion_negative(ctx.card, ante)
            end
        end
        return calculate(ctx, ...)
    end
end

return { enabled = true }
