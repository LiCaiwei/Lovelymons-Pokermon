local SUIT_ORDER = { "Hearts", "Diamonds", "Clubs", "Spades" }

local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function hand_stats(context)
    local full = context.full_hand or context.scoring_hand or {}
    local counts = {}
    for _, c in ipairs(full) do
        local suit = c and c.base and c.base.suit
        if suit then counts[suit] = (counts[suit] or 0) + 1 end
    end
    local suit_count = 0
    for _, suit in ipairs(SUIT_ORDER) do
        if (counts[suit] or 0) > 0 then suit_count = suit_count + 1 end
    end
    return #full, suit_count, counts
end

local function top_two_suits(counts)
    local ranked = {}
    for i, suit in ipairs(SUIT_ORDER) do
        local n = counts[suit] or 0
        if n > 0 then ranked[#ranked + 1] = { suit = suit, n = n, order = i } end
    end
    table.sort(ranked, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.order < b.order
    end)
    local out = {}
    for i = 1, math.min(2, #ranked) do out[#out + 1] = ranked[i].suit end
    return out
end

local function playing_cards_ready()
    return G and G.GAME and G.GAME.blind and G.playing_cards
end

local function clear_debuffs()
    if not playing_cards_ready() or not (G.GAME and G.GAME.blind) then return end
    for _, c in ipairs(G.playing_cards) do
        SMODS.debuff_card(c, false, "lovely_crocalor")
    end
end

local function apply_debuffs(suits)
    clear_debuffs()
    if not playing_cards_ready() or not suits or #suits == 0 then return end
    for _, c in ipairs(G.playing_cards) do
        local suit = c and c.base and c.base.suit
        for _, s in ipairs(suits) do
            if suit == s then
                SMODS.debuff_card(c, true, "lovely_crocalor")
                break
            end
        end
    end
end

local function contains_suit(full, suits)
    for _, c in ipairs(full or {}) do
        local suit = c and c.base and c.base.suit
        for _, s in ipairs(suits or {}) do
            if suit == s then return true end
        end
    end
    return false
end

local function recalc_all()
    if not playing_cards_ready() then return end
    for _, c in ipairs(G.playing_cards) do
        SMODS.recalc_debuff(c)
    end
end

-- 充能会让 mult / mult_mod 变成 2.4000000000000004 这类带尾巴的数，显示前统一裁掉
local function fmt_num(v)
    local s = string.format("%.2f", (v or 0) + 1e-9)
    return (s:gsub("0+$", ""):gsub("%.$", ""))
end

local fuecoco = {
    name = "fuecoco",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = 1, streak = 0 }, evo_rqmt = 10 },
    lovely_energy_cap = 3,
    loc_vars = function(self, info_queue, center)
        local e = center.ability and center.ability.extra
        return { vars = {
            fmt_num((e and e.mult) or 0),
            fmt_num((e and e.mult_mod) or 1),
        } }
    end,
    rarity = 2,
    cost = 4,
    gen = 9,
    stage = "Basic",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    poke_custom_values_to_keep = { "last_suits", "last_count" },
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local count, suits = hand_stats(context)
            e.hand_count, e.hand_suits = count, suits
        end
        local ret = nil
        if context.joker_main then
            local count, suits = e.hand_count, e.hand_suits
            if count == nil then count, suits = 0, 0 end
            if e.last_count ~= nil then
                if e.last_count == count and e.last_suits == suits then
                    e.mult = e.mult + e.mult_mod
                    e.streak = (e.streak or 0) + 1
                else
                    e.mult = 0
                    e.streak = 0
                end
            end
            e.last_suits, e.last_count = suits, count
            e.hand_count, e.hand_suits = nil, nil            if e.mult ~= 0 then ret = { mult = e.mult } end
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_crocalor", e.mult, self.config.evo_rqmt)
        return ret or evo
    end,
    attributes = { "mult", "scaling", "condition_evo" },
}

local crocalor = {
    name = "crocalor",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = 2, streak = 0 }, evo_rqmt = 30 },
    lovely_energy_cap = 3,
    loc_vars = function(self, info_queue, center)
        local e = center.ability and center.ability.extra
        return { vars = {
            fmt_num((e and e.mult) or 0),
            fmt_num((e and e.mult_mod) or 2),
        } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 9,
    stage = "One",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    poke_custom_values_to_keep = { "last_suits", "last_count" },
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local count, suits, counts = hand_stats(context)
            card.lovely_reset_pending = false
            if e.debuffed_suits then
                if not contains_suit(context.full_hand or context.scoring_hand, e.debuffed_suits) then
                    e.mult = e.mult + e.mult_mod
                    e.streak = e.streak + 1
                else
                    card.lovely_reset_pending = true
                end
            end
            e.last_suits, e.last_count = suits, count
            card.lovely_counts = counts
        end
        if context.after and not context.blueprint then
            if card.lovely_reset_pending then
                e.mult = math.max(0, e.mult - e.mult_mod)
                e.streak = 0
                card.lovely_reset_pending = false
            end
            local suits = top_two_suits(card.lovely_counts or {})
            apply_debuffs(suits)
            e.debuffed_suits = suits
            card.lovely_counts = nil
        end
        if context.joker_main and e.mult ~= 0 then
            return { mult = e.mult }
        end
        if context.evolution and not context.blueprint and not card.gone
            and e.mult >= self.config.evo_rqmt
            and not next(SMODS.find_card("j_poke_everstone")) then
            clear_debuffs()
            e.debuffed_suits = nil
            G.E_MANAGER:add_event(Event({
                func = function()
                    recalc_all()
                    return true
                end,
            }))
        end
        return pokermon.scaling_evo(self, card, context, "j_lovely_skeledirge",
            e.mult, self.config.evo_rqmt)
    end,
    remove_from_deck = function(self, card, from_debuff)
        clear_debuffs()
    end,
    attributes = { "mult", "scaling", "condition_evo", "debuff" },
}

local skeledirge = {
    name = "skeledirge",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = 2, Xmult = 1, Xmult_mod = 0.1 } },
    lovely_energy_cap = 3,
    loc_vars = function(self, info_queue, center)
        return { vars = {
            fmt_num(center.ability.extra.mult),
            fmt_num(center.ability.extra.Xmult),
            fmt_num(center.ability.extra.mult_mod),
            fmt_num(center.ability.extra.Xmult_mod),
        } }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 9,
    stage = "Two",
    ptype = "Fire",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local count, suits = hand_stats(context)
            if e.last_count and count == e.last_count and suits == e.last_suits then
                e.mult = e.mult + e.mult_mod
                e.Xmult = e.Xmult + e.Xmult_mod
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_torch_song_ex", "闪焰高歌！") })
            end
            e.last_suits, e.last_count = suits, count
        end
        if context.joker_main then
            local ret = {}
            if e.mult ~= 0 then ret.mult = e.mult end
            if e.Xmult ~= 1 then ret.Xmult = e.Xmult end
            if next(ret) then return ret end
        end
        if context.debuff_card and not context.blueprint and not card.debuff then
            local target = context.debuff_card
            local is_joker = target and ((target.area == G.jokers)
                or (target.config and target.config.center and target.config.center.set == "Joker"))
            if target and target ~= card and not is_joker then
                return { prevent_debuff = true }
            end
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        clear_debuffs()
        recalc_all()
    end,
    remove_from_deck = function(self, card, from_debuff)
        recalc_all()
    end,
    attributes = { "mult", "xmult", "scaling", "debuff" },
}

return {
    name = "Fuecoco Family",
    enabled = true,
    list = { fuecoco, crocalor, skeledirge },
}
