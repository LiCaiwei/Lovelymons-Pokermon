-- 阿罗拉六尾 037 → 阿罗拉九尾 038
-- 六尾：每张被弃置的 9 有 1/3 概率生成一张"你等级最高牌型"的星球牌；使用冰之石进化。
-- 九尾：携带一张负片入迷（Trance），弃置 9 的概率提升到 1/2。

local PLANET = "Planet"
local TRANCE = "c_trance"

-- 等级相同时先看哪个牌型你打得最多，再相同就按这个顺序取（强的在前），保证结果稳定
local HAND_ORDER = {
    "Flush Five", "Flush House", "Five of a Kind", "Straight Flush",
    "Four of a Kind", "Full House", "Flush", "Straight",
    "Three of a Kind", "Two Pair", "Pair", "High Card",
}
local HAND_INDEX = {}
for i, hand in ipairs(HAND_ORDER) do HAND_INDEX[hand] = i end

-- 找玩家等级最高的牌型对应的星球牌 key
local function best_planet_key()
    local hands = (G.GAME and G.GAME.hands) or {}
    local best_hand, best_level, best_played = nil, -1, -1
    for hand, info in pairs(hands) do
        -- visible = false 是还没解锁出来的牌型（比如没打过的同花五条），不参与挑选
        if info.visible ~= false then
            local lv = info.level or 1
            local played = info.played or 0
            local id = HAND_INDEX[hand] or (#HAND_ORDER + 1)
            local better
            if not best_hand then
                better = true
            elseif lv ~= best_level then
                better = lv > best_level
            elseif played ~= best_played then
                better = played > best_played
            else
                better = id < (HAND_INDEX[best_hand] or (#HAND_ORDER + 1))
            end
            if better then
                best_hand, best_level, best_played = hand, lv, played
            end
        end
    end
    if not best_hand then return nil end
    for _, center in pairs(G.P_CENTERS) do
        if center.set == PLANET and center.config and center.config.hand_type == best_hand then
            return center.key
        end
    end
end

-- 生成一张星球牌（幻灵牌槽满就跳过）
local function spawn_planet(key)
    key = key or best_planet_key()
    if not key then return end
    G.E_MANAGER:add_event(Event({
        trigger = 'before',
        delay = 0.0,
        func = function()
            if #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit then
                G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + 1
                local c = create_card(PLANET, G.consumeables, nil, nil, nil, nil, key, 'lovely_alolan_vulpix')
                c:add_to_deck()
                G.consumeables:emplace(c)
                G.GAME.consumeable_buffer = 0
            end
            return true
        end
    }))
end

-- 弃牌时统计点数 9 的成功次数：每命中一张 9 生成一张星球牌
local function discard_nines(card, context, key)
    if not context.pre_discard or context.blueprint or context.hook then return end
    local e = card.ability.extra
    local hits, n = 0, 0
    local planet_key = nil
    for _, c in ipairs(context.full_hand or {}) do
        if c:get_id() == 9 and not c.debuff then
            n = n + 1
            if SMODS.pseudorandom_probability(card, key .. n, e.num, e.dem, key) then
                hits = hits + 1
                planet_key = planet_key or best_planet_key()
                if planet_key then spawn_planet(planet_key) end
            end
        end
    end
    if hits > 0 then
        return {
            message = localize('k_plus_planet'),
            colour = G.C.BLUE,
        }
    end
end

local alolan_vulpix = {
    name = "alolan_vulpix",
    designer = "Licaiwei&Hans",
    config = { extra = { num = 1, dem = 3 } },
    item_req = "icestone",
    loc_vars = function(self, info_queue, center)
        local e = center.ability.extra
        info_queue[#info_queue + 1] = G.P_CENTERS.c_poke_icestone
        local num, dem = SMODS.get_probability_vars(center, e.num, e.dem, 'lovely_alolan_vulpix')
        return { vars = { num, dem } }
    end,
    rarity = 1,
    cost = 4,
    gen = 1,
    stage = "Basic",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        local ret = discard_nines(card, context, 'lovely_alolan_vulpix')
        if ret then return ret end
        return pokermon.item_evo(self, card, context, "j_lovely_alolan_ninetales")
    end,
    attributes = { "discard", "rank", "nine", "planet", "chance", "item_evo" },
}

local alolan_ninetales = {
    name = "alolan_ninetales",
    designer = "Licaiwei&Hans",
    config = { extra = { num = 1, dem = 2 } },
    loc_vars = function(self, info_queue, center)
        local e = center.ability.extra
        info_queue[#info_queue + 1] = { set = "Spectral", key = TRANCE }
        local num, dem = SMODS.get_probability_vars(center, e.num, e.dem, 'lovely_alolan_ninetales')
        return { vars = { num, dem } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 1,
    stage = "One",
    ptype = "Fairy",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        return discard_nines(card, context, 'lovely_alolan_ninetales')
    end,
    add_to_deck = function(self, card, from_debuff)
        -- 携带一张负片入迷，不占幻灵牌槽
        if not from_debuff and not card.ability.extra.trance_given then
            card.ability.extra.trance_given = true
            pokermon.create_consumeable({ key = TRANCE, edition = 'e_negative' })
        end
    end,
    attributes = { "discard", "rank", "nine", "planet", "chance" },
}

return {
    name = "Alolan Vulpix Family",
    enabled = true,
    list = { alolan_vulpix, alolan_ninetales },
}
