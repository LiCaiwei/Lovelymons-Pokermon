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

local EDITIONS = { "e_foil", "e_holo", "e_polychrome" }

local function random_edition(tag)
    local roll = math.floor(pseudorandom("lovely_garticuno_" .. tag) * #EDITIONS) + 1
    if roll > #EDITIONS then roll = #EDITIONS end
    return EDITIONS[roll]
end

local galarian_articuno = {
    name = "galarian_articuno",
    pokermon_sprite = pick_sprite({ "galarian_articuno", "articuno" }),
    designer = "Licaiwei&Hans",
    config = { extra = { last_round = -1 } },
    rarity = 4,
    cost = 20,
    gen = 8,
    stage = "Legendary",
    ptype = "Psychic",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "modify_card", "editions" },
    loc_vars = function(self, info_queue, center)
        return { vars = {} }
    end,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers and not context.blueprint
            and context.scoring_hand and #context.scoring_hand > 0 then
            local e = card.ability.extra
            local r = (G.GAME and G.GAME.round) or 0
            if e.last_round ~= r then
                e.last_round = r
                local tag = tostring(r)
                local done = 0
                for _, c in ipairs(context.scoring_hand) do
                    if done >= 3 then break end
                    if not c.edition then
                        done = done + 1
                        pokermon.convert_cards(c, {
                            edition = random_edition(tag .. "_" .. done),
                        }, true, true)
                    end
                end
                card_eval_status_text(card, 'extra', nil, nil, nil, {
                    message = shout_text("lovely_galarian_articuno_ex", "冰冷视线！"),
                    colour = G.C.PURPLE,
                })
            end
        end
    end,
}

return {
    name = "GalarianArticunoCard",
    enabled = true,
    list = { galarian_articuno },
    family = {},
}
