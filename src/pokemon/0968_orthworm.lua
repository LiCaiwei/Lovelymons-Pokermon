local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local SUBSTITUTE_KEY = "j_lovely_substitute"
local TAIL_KEY = "j_lovely_orthworm_tail"

local function add_discard(amount)
    G.GAME.round_resets.discards = G.GAME.round_resets.discards + amount
    ease_discard(amount)
end

local function create_token(key)
    local card = SMODS.create_card({
        set = "Joker",
        key = key,
        area = G.jokers,
        no_edition = true,
    })
    if not card then return end
    card:add_to_deck()
    G.jokers:emplace(card)
    card:set_cost()
    card:juice_up(0.4, 0.4)
end

local orthworm = {
    name = "orthworm",
    designer = "Hans",
    config = { extra = { chips = 100 } },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = { set = "Other", key = "lovely_substitute_token" }
            info_queue[#info_queue + 1] = { set = "Other", key = "lovely_tail_token" }
        end
        return { vars = { card.ability.extra.chips } }
    end,
    rarity = 1,
    cost = 4,
    gen = 9,
    stage = "Basic",
    ptype = "Metal",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        if context.joker_main then
            return { chips = card.ability.extra.chips }
        end
        if context.selling_self and not context.blueprint then
            card_eval_status_text(card, "extra", nil, nil, nil, {
                message = shout_text("lovely_orthworm_ex", "断尾！"),
                colour = G.C.CHIPS,
                instant = true,
            })
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.35,
                func = function()
                    create_token(SUBSTITUTE_KEY)
                    create_token(TAIL_KEY)
                    return true
                end,
            }))
        end
    end,
    attributes = { "chips" },
}

local substitute = {
    key = "substitute",
    name = "substitute",
    artist = "Licaiwei",
    atlas = "jokers",
    pos = { x = 7, y = 0 },
    config = { extra = { chips = 50 } },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.chips } }
    end,
    rarity = 1,
    cost = 2,
    unlocked = true,
    discovered = true,
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    in_pool = function() return false end,
    calculate = function(self, card, context)
        if context.joker_main then
            return { chips = card.ability.extra.chips }
        end
    end,
}

local orthworm_tail = {
    key = "orthworm_tail",
    name = "orthworm_tail",
    artist = "Licaiwei",
    atlas = "jokers",
    pos = { x = 8, y = 0 },
    config = { extra = { discards = 1 } },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.discards } }
    end,
    rarity = 1,
    cost = 2,
    unlocked = true,
    discovered = true,
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    in_pool = function() return false end,
    add_to_deck = function(self, card, from_debuff)
        add_discard(card.ability.extra.discards)
    end,
    remove_from_deck = function(self, card, from_debuff)
        add_discard(-card.ability.extra.discards)
    end,
}

SMODS.Joker(substitute)
SMODS.Joker(orthworm_tail)

return {
    name = "Orthworm",
    enabled = true,
    list = { orthworm },
    family = { "orthworm", "substitute", "orthworm_tail" },
}
