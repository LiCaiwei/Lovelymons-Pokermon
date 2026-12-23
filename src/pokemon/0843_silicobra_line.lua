local has_gmax = SMODS.Rarities and SMODS.Rarities.agar_gmax
local announced = setmetatable({}, {__mode = "kv"})

local function has_trigger(ctx, form)
    for _, c in ipairs(ctx.scoring_hand or {}) do
        if not c.debuff then
            if form == "snake" then
                if c:is_suit("Diamonds") or SMODS.has_enhancement(c, "m_stone") then return true end
            elseif pokermon.is_desert(c) then
                return true
            end
        end
    end
    if form == "baby" then return false end
    for _, c in ipairs(G.hand and G.hand.cards or {}) do
        if not c.debuff then
            if form == "giant" and pokermon.is_desert(c) then return true end
            if form == "snake" and c.config.center.key == "m_steel" and (c.ability.h_x_mult or 0) > 0 then
                return true
            end
        end
    end
    return false
end

local function announce(card, ctx, form)
    if ctx.after and not ctx.blueprint then announced[card] = nil end
    if not ctx.before or ctx.blueprint or ctx.retrigger_joker or ctx.repetition or card.debuff then return end
    local hand = ctx.full_hand or ctx.scoring_hand or ctx
    if announced[card] == hand or not has_trigger(ctx, form) then return end
    local giant = form == "giant"
    announced[card] = hand
    card_eval_status_text(card, "extra", nil, nil, nil, {
        message = localize(giant and "lovely_gmax_sandblast" or "lovely_glare"),
        colour = giant and (G.C.RARITY.agar_gmax or G.C.RED) or G.C.ORANGE,
    })
end

-- Replace only the native Steel factor. Never change the playing card's saved ability.
local steel_factor = 1.8
local previous = Card.get_chip_h_x_mult
function Card:get_chip_h_x_mult(...)
    local value = previous(self, ...)
    if value and value > 0 and self.config.center.key == "m_steel"
        and G.jokers and next(SMODS.find_card("j_lovely_sandaconda")) then
        return value + (steel_factor - G.P_CENTERS.m_steel.config.h_x_mult)
    end
    return value
end

local function make(name, stage, rarity, cost, extra, attributes)
    return {
        name = name, stage = stage, rarity = rarity, cost = cost,
        gen = 8, ptype = "Earth", designer = "Licaiwei",
        blueprint_compat = true, perishable_compat = true, eternal_compat = true,
        config = {extra = extra}, attributes = attributes,
        loc_vars = function(self, queue, card)
            local e = card.ability.extra
            if name ~= "sandaconda" then
                queue[#queue+1] = {set = "Other", key = "desert_card"}
            end
            return {vars = {e.chips, e.rounds or e.mult, e.held or steel_factor}}
        end,
    }
end

local baby = make("silicobra", "Basic", 1, 4, {chips = 20, rounds = 5}, {"chips", "round_evo"})
function baby:calculate(card, ctx)
    announce(card, ctx, "baby")
    if ctx.individual and ctx.cardarea == G.play and not ctx.other_card.debuff
        and pokermon.is_desert(ctx.other_card) then
        return {chips = card.ability.extra.chips}
    end
    return pokermon.level_evo(self, card, ctx, "j_lovely_sandaconda")
end

local snake = make("sandaconda", "One", 2, 6, {chips = 30, mult = 10}, {"chips", "mult", "passive"})
snake.gmax = has_gmax and "gmax_sandaconda" or nil
function snake:calculate(card, ctx)
    announce(card, ctx, "snake")
    if not ctx.individual or ctx.cardarea ~= G.play or ctx.other_card.debuff then return end
    local other, e = ctx.other_card, card.ability.extra
    local diamond = other:is_suit("Diamonds")
    local stone = SMODS.has_enhancement(other, "m_stone")
    if diamond or stone then
        return {chips = diamond and e.chips or nil, mult = stone and e.mult or nil}
    end
end

local giant = make("gmax_sandaconda", "Gigantamax",
    "agar_gmax", 12, {chips = 50, mult = 15, held = 1.5},
    {"chips", "mult", "xmult"})
giant.dependencies = { "Agarmons" }
giant.display_size = {w = 71 * 1.2, h = 95 * 1.2}
giant.perishable_compat = false
giant.lovely_own_callout = true
giant.in_pool = function() return false end
function giant:calculate(card, ctx)
    announce(card, ctx, "giant")
    if not ctx.individual or ctx.end_of_round or ctx.other_card.debuff
        or not pokermon.is_desert(ctx.other_card) then return end
    local e = card.ability.extra
    if ctx.cardarea == G.play then return {chips = e.chips, mult = e.mult} end
    if ctx.cardarea == G.hand then return {x_mult = e.held} end
end

local list = {baby, snake}
if has_gmax then list[#list + 1] = giant end
return {name = "Silicobra Family", enabled = true, list = list}
