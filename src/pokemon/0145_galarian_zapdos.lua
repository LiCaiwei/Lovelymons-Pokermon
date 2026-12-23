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

local MONEY_MOD = 2
local CHIP_MOD = 20

local function current_chips(e)
    local round = G.GAME and G.GAME.current_round
    -- joker_main runs before Balatro consumes the hand, so describe/score
    -- the number that remains after this play.
    local hands_left = math.max(0, (round and (round.hands_left or 0) or 0) - 1)
    local dollars = ((G.GAME and G.GAME.dollars) or 0) + ((G.GAME and G.GAME.dollar_buffer) or 0)
    local money_steps = math.floor(dollars / MONEY_MOD)
    return hands_left * money_steps * (e.chip_mod or CHIP_MOD)
end

local galarian_zapdos = {
    name = "galarian_zapdos",
    pokermon_sprite = pick_sprite({ "galarian_zapdos", "zapdos" }),
    designer = "Licaiwei&Hans",
    config = { extra = { money_mod = MONEY_MOD, chip_mod = CHIP_MOD } },
    rarity = 4,
    cost = 20,
    gen = 8,
    stage = "Legendary",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "chips", "economy" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        return { vars = {
            e.chip_mod or CHIP_MOD,
            MONEY_MOD,
            current_chips(e),
        } }
    end,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local chips = current_chips(card.ability.extra)
            if chips > 0 then
                card_eval_status_text(card, 'extra', nil, nil, nil, {
                    message = shout_text("lovely_galarian_zapdos_ex", "雷鸣蹴击！"),
                    colour = G.C.CHIPS,
                })
            end
        end
        if context.joker_main then
            local chips = current_chips(card.ability.extra)
            if chips > 0 then
                return { chips = chips }
            end
        end
    end,
}

return {
    name = "GalarianZapdosCard",
    enabled = true,
    list = { galarian_zapdos },
    family = {},
}
