local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local POS = {
    [0] = { x = 2, y = 1 },
    [1] = { x = 4, y = 1 },
}

local WISH = "j_lovely_wishiwashi"
local SCHOOL_KEY = "j_lovely_wishiwashi_school"

local function form_of(j)
    local e = j and j.ability and j.ability.extra
    if type(e) ~= "table" then return 0 end
    return e.form or 0
end

local function alive(j)
    local e = j and j.ability and j.ability.extra
    return j and G.jokers and j.area == G.jokers and not (type(e) == "table" and e.dead)
end

local function pool()
    local out = {}
    for _, j in ipairs(SMODS.find_card(WISH)) do
        if alive(j) and form_of(j) == 0 then out[#out + 1] = j end
    end
    return out
end

local function first_wish()
    local list = pool()
    return list[1]
end

local function fmt(n)
    local v = string.format("%.2f", n or 0)
    v = v:gsub("0+$", ""):gsub("%.$", "")
    return v
end

local function is_neg(card)
    return card and card.edition and card.edition.negative and true or false
end

local function spawn_part(neg)
    local c = SMODS.create_card({ set = "Joker", area = G.jokers, key = WISH })
    if not c then return end
    if neg then c:set_edition("e_negative", true) end
    c:add_to_deck()
    G.jokers:emplace(c)
    c:set_cost()
end

local function merge_up(self, card)
    local e = card.ability.extra
    local list = pool()
    if #list < (e.goal or 5) then return end
    local parts = {}
    for _, j in ipairs(list) do
        if j ~= card then
            parts[#parts + 1] = { neg = is_neg(j) }
            j.ability.extra.dead = true
            pokermon.remove_card(j, card)
        end
    end
    e.parts = parts
    e.form = 1
    e.merge_hand = G.GAME.current_round and G.GAME.current_round.hands_played or 0
    self:set_sprites(card)
    card:juice_up(0.6, 0.6)
    card_eval_status_text(card, 'extra', nil, nil, nil, {
        message = shout_text("lovely_wishiwashi_call", "鱼群！"),
        colour = G.C.MULT,
        instant = true,
    })
end

local function break_up(self, card)
    local e = card.ability.extra
    local parts = e.parts or {}
    local victim = nil
    for i, p in ipairs(parts) do
        if p.neg then victim = i break end
    end
    if not victim then victim = #parts end
    if victim and victim > 0 then table.remove(parts, victim) end
    e.parts = {}
    e.form = 0
    for _, p in ipairs(parts) do spawn_part(p.neg) end
    self:set_sprites(card)
    card:juice_up(0.5, 0.5)
    card_eval_status_text(card, 'extra', nil, nil, nil, {
        message = shout_text("lovely_wishiwashi_split", "解体…"),
        colour = G.C.RED,
        instant = true,
    })
end

local function release(self, card)
    local e = card.ability.extra
    local parts = e.parts or {}
    e.parts = {}
    e.form = 0
    for _, p in ipairs(parts) do spawn_part(p.neg) end
    self:set_sprites(card)
    card:juice_up(0.5, 0.5)
    card_eval_status_text(card, 'extra', nil, nil, nil, {
        message = shout_text("lovely_wishiwashi_split", "解体…"),
        colour = G.C.RED,
        instant = true,
    })
end

local wishiwashi = {
    name = "wishiwashi",
    designer = "Licaiwei&Hans",
    config = { extra = { form = 0, parts = {}, chips = 8, gain = 0.3, goal = 5, merge_hand = 0 } },
    loc_vars = function(self, info_queue, center)
        local cfg = self.config.extra
        local e = (center and center.ability and center.ability.extra) or {}
        local n = 1 + #(e.parts or {})
        return {
            vars = { e.chips or cfg.chips, e.goal or cfg.goal, fmt((e.gain or cfg.gain) * n), n, fmt(e.gain or cfg.gain) },
            key = ((e.form or 0) == 1) and SCHOOL_KEY or nil,
        }
    end,
    rarity = 2,
    cost = 3,
    gen = 7,
    stage = "Basic",
    ptype = "Water",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    set_ability = function(self, card, initial, delay_sprites)
        card.ability.extra = card.ability.extra or {}
        card.ability.extra.form = card.ability.extra.form or 0
        card.ability.extra.parts = card.ability.extra.parts or {}
    end,
    set_sprites = function(self, card, front)
        if not card.children or not card.children.center or not card.ability then return end
        card.children.center:set_sprite_pos(POS[form_of(card)] or POS[0])
    end,
    add_to_deck = function(self, card, from_debuff)
        self:set_sprites(card)
    end,
    update = function(self, card, dt)
        if G.STAGE ~= G.STAGES.RUN or not G.jokers then return end
        local e = card.ability and card.ability.extra
        if not e or e.dead or not alive(card) then return end
        if (e.form or 0) ~= 1 then return end
        local round = G.GAME.current_round
        if not round or not G.GAME.round_resets then return end
        if G.STATE ~= G.STATES.SELECTING_HAND then return end
        local left = round.hands_left or 0
        local total = G.GAME.round_resets.hands or 4
        local need = (G.GAME.blind and G.GAME.blind.chips) or 0
        local got = (G.GAME.chips or 0) + (G.GAME.chips_text_buffer or 0)
        if (round.hands_played or 0) > (e.merge_hand or 0) and left > 0 and left <= total / 2 and got < need then
            break_up(self, card)
        end
    end,
    calculate = function(self, card, context)
        local cfg = self.config.extra
        local e = card.ability.extra or {}

        if context.setting_blind and not context.blueprint then
            if card == first_wish() then
                merge_up(self, card)
            end
            return
        end

        if (context.reroll_shop or context.starting_shop) and not context.blueprint and (e.form or 0) == 0 then
            if card == first_wish() then
                if SMODS.pseudorandom_probability(card, "lovely_wishiwashi_negative", 1, 10) then
                    local add = SMODS.create_card({ set = "Joker", area = G.shop_jokers, key = WISH })
                    if add then
                        add:set_edition("e_negative", true)
                        pokermon.add_shop_card(add, card, false)
                        add.cost = 2
                    end
                end
            end
        end

        if context.end_of_round and not context.blueprint and context.main_eval and context.game_over == false and (e.form or 0) == 1 then
            release(self, card)
            return
        end

        if context.individual and context.cardarea == G.play and not context.blueprint then
            if (e.form or 0) == 1 then
                return {
                    x_mult = (e.gain or cfg.gain) * (1 + #(e.parts or {})),
                    card = card,
                }
            end
            return {
                chips = e.chips or cfg.chips,
                card = card,
            }
        end
    end,
    attributes = { "chips", "xmult", "duplicates" },
}

return {
    name = "Wishiwashi",
    enabled = true,
    list = { wishiwashi },
    family = {
        { key = "wishiwashi", form = 0 },
        { key = "wishiwashi", form = 1 },
    },
}
