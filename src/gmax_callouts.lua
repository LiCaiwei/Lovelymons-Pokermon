local MOVES = {
    ["gmax_venusaur"] = "超极巨灰飞鞭灭！",
    ["gmax_charizard"] = "超极巨地狱灭焰！",
    ["gmax_blastoise"] = "超极巨水炮轰灭！",
    ["gmax_butterfree"] = "超极巨蝶影蛊惑！",
    ["gmax_pikachu"] = "超极巨万雷轰顶！",
    ["gmax_meowth"] = "超极巨特大金币！",
    ["gmax_machamp"] = "超极巨会心一击！",
    ["gmax_gengar"] = "超极巨幻影幽魂！",
    ["gmax_kingler"] = "超极巨激漩泡涡！",
    ["gmax_lapras"] = "超极巨极光旋律！",
    ["gmax_eevee"] = "超极巨热情拥抱！",
    ["gmax_snorlax"] = "超极巨资源再生！",
    ["gmax_melmetal"] = "超极巨液金熔击！",
    ["gmax_centiskorch"] = "超极巨百火焚野！",
    ["gmax_copperajah"] = "超极巨钢铁阵法！",
    ["gmax_urshifu_single_strike"] = "超极巨夺命一击！",
    ["gmax_urshifu_rapid_strike"] = "超极巨流水连击！",
    ["gmax_inteleon"] = "超极巨狙击神射！",
    ["gmax_garbodor"] = "超极巨臭气冲天！",
    ["gmax_drednaw"] = "超极巨岩阵以待！",
    ["gmax_corviknight"] = "超极巨旋风袭卷！",
    ["gmax_toxtricity"] = "超极巨异毒电场！",
    ["gmax_alcremie"] = "超极巨幸福圆满！",
    ["gmax_duraludon"] = "超极巨劣化衰变！",
    ["gmax_orbeetle"] = "超极巨天道七星！",
    ["gmax_coalossal"] = "超极巨炎石喷发！",
    ["gmax_sandaconda"] = "超极巨沙尘漫天！",
    ["gmax_grimmsnarl"] = "超极巨睡魔降临！",
    ["gmax_flapple"] = "超极巨酸不溜丢！",
    ["gmax_appletun"] = "超极巨琼浆玉液！",
    ["gmax_hatterene"] = "超极巨天谴雷诛！",
    ["gmax_rillaboom"] = "超极巨狂擂乱打！",
}
local function localized(name)
    local key = "lovely_gmaxmove_" .. name
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return MOVES[name] end
    return s
end

local NAMES = {}
for name in pairs(MOVES) do NAMES[#NAMES + 1] = name end

local function gmax_colour()
    local c = G.C.RARITY and G.C.RARITY["agar_gmax"]
    return c or G.C.RED
end

local MOVE_CACHE = {}

local function move_of(card)
    local key = card and card.config and card.config.center and card.config.center.key
    if type(key) ~= "string" then return nil end
    if card.config.center.lovely_own_callout then return nil end
    local hit = MOVE_CACHE[key]
    if hit ~= nil then return hit or nil end
    for _, name in ipairs(NAMES) do
        if key:sub(-#name) == name then
            MOVE_CACHE[key] = localized(name)
            return MOVE_CACHE[key]
        end
    end
    MOVE_CACHE[key] = false
    return nil
end

if type(eval_card) == "function" then
    local raw_eval_card = eval_card
    eval_card = function(card, context)
        local a, b = raw_eval_card(card, context)
        if context and context.before and context.cardarea == G.jokers
            and not context.blueprint and card and not card.debuff then
            local move = move_of(card)
            if move then
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = move,
                    colour = gmax_colour(),
                })
            end
        end
        return a, b
    end
end

local function fmt(n)
    local v = string.format("%.2f", n or 0)
    v = v:gsub("0+$", ""):gsub("%.$", "")
    return v
end

local function def_xmult_value(calc)
    return {
        text = {
            { text = "X", colour = G.C.MULT },
            { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
        },
        calc_function = function(card)
            card.joker_display_values.v = fmt(calc(card))
        end,
        mod_function = function(card)
            return { x_mult = calc(card) }
        end,
    }
end

local function extra(card)
    return (card.ability and card.ability.extra) or {}
end

local DEFS = {}

DEFS["j_poke_gmax_venusaur"] = def_xmult_value(function(card)
    local e = extra(card)
    return (e.Xmult_mod or 0) * ((G.hand and #G.hand.cards) or 0)
end)

DEFS["j_poke_gmax_charizard"] = def_xmult_value(function(card)
    local e = extra(card)
    return (e.Xmult_mod or 0) * ((G.GAME and G.GAME.current_round and G.GAME.current_round.discards_used) or 0)
end)

DEFS["j_poke_gmax_blastoise"] = def_xmult_value(function(card)
    local e = extra(card)
    return (e.Xmult_mod or 0) * ((G.GAME and G.GAME.current_round and G.GAME.current_round.hands_left) or 0)
end)

DEFS["j_poke_gmax_butterfree"] = {
    text = {
        { text = "+", colour = G.C.MULT },
        { ref_table = "card.ability.extra", ref_value = "mult", retrigger_type = "mult", colour = G.C.MULT },
    },
    text_config = { colour = G.C.MULT },
}

DEFS["j_poke_gmax_pikachu"] = {
    text = {
        { text = "$", colour = G.C.MONEY },
        { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MONEY },
    },
    calc_function = function(card)
        local gap = math.ceil((G.GAME.interest_cap - G.GAME.dollars) / 5)
        card.joker_display_values.v = math.max(gap, 0) * (extra(card).money_mod or 0)
    end,
}

DEFS["j_poke_gmax_meowth"] = {
    text = {
        { text = "$", colour = G.C.MONEY },
        { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MONEY },
    },
    calc_function = function(card)
        card.joker_display_values.v = extra(card).money1 or 0
    end,
}

DEFS["j_poke_gmax_machamp"] = def_xmult_value(function(card)
    return extra(card).Xmult_multi or 0
end)

DEFS["j_poke_gmax_gengar"] = def_xmult_value(function(card)
    return extra(card).Xmult_multi or 0
end)

DEFS["j_poke_gmax_kingler"] = {
    text = {
        { text = localize { type = "name_text", set = "Edition", key = "e_foil" }, colour = G.C.EDITION },
    },
}

DEFS["j_poke_gmax_lapras"] = {
    text = {
        { text = "重", colour = G.C.BLUE },
        { ref_table = "card.ability.extra", ref_value = "retriggers", colour = G.C.BLUE },
    },
}

DEFS["j_poke_gmax_eevee"] = def_xmult_value(function(card)
    return extra(card).Xmult or 0
end)

DEFS["j_poke_gmax_snorlax"] = def_xmult_value(function(card)
    return extra(card).Xmult or 0
end)

DEFS["j_poke_gmax_melmetal"] = {
    text = {
        { text = "+", colour = G.C.CHIPS },
        { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.CHIPS },
    },
    reminder_text = {
        { text = "抽取", colour = G.C.CHIPS },
    },
    calc_function = function(card)
        local metal = 0
        if pokermon and pokermon.find_cards_by_ptype then
            metal = pokermon.find_cards_by_ptype(card, "Metal", true) or 0
        end
        card.joker_display_values.v = 1 + (extra(card).draw_mod or 0) * math.floor(metal / 2)
    end,
}

DEFS["j_poke_gmax_centiskorch"] = {
    text = {
        { text = "+", colour = G.C.MULT },
        { ref_table = "card.ability.extra", ref_value = "mult_mod", colour = G.C.MULT },
    },
    reminder_text = {
        { text = "永久", colour = G.C.MULT },
    },
}

DEFS["j_poke_gmax_urshifu_single_strike"] = def_xmult_value(function(card)
    return extra(card).Xmult1 or 0
end)

DEFS["j_poke_gmax_urshifu_rapid_strike"] = {
    text = {
        { text = "X", colour = G.C.MULT },
        { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
    },
    reminder_text = {
        { text = "每张", colour = G.C.MULT },
    },
    calc_function = function(card)
        card.joker_display_values.v = fmt(extra(card).Xmult_mod or 0)
    end,
}

if JokerDisplay and JokerDisplay.Definitions then
    for key, d in pairs(DEFS) do
        if not JokerDisplay.Definitions[key] or not next(JokerDisplay.Definitions[key]) then
            JokerDisplay.Definitions[key] = d
        end
    end
end

return { enabled = true }
