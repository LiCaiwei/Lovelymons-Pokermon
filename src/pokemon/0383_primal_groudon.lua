local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function ultra_present()
    if G and G.GAME and G.GAME.lovely_ultra then return true end
    for _, j in ipairs((G and G.jokers and G.jokers.cards) or {}) do
        local c = j.config and j.config.center
        local key = tostring((c and c.key) or "")
        if key:find("necrozma") then
            local e = type(j.ability and j.ability.extra) == "table" and j.ability.extra or {}
            if (e.form or 0) == 3 or key:find("ultra") then return true end
        end
    end
    return false
end

local function other_primal_present()
    for _, j in ipairs((G and G.jokers and G.jokers.cards) or {}) do
        local c = j.config and j.config.center
        local key = tostring((c and c.key) or "")
        if key:find("primal_kyogre") then return true end
    end
    return false
end

local primal_groudon = {
    dependencies = { "Agarmons" },
    name = "primal_groudon",
    pokermon_sprite = "primal_groudon",
    designer = "Licaiwei&Hans",
    config = { extra = {} },
    rarity = 4,
    cost = 20,
    gen = 3,
    stage = "Legendary",
    in_pool = function() return false end,
    ptype = "Earth",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        if context.before and context.cardarea == G.jokers and not context.blueprint
            and not other_primal_present() then
            card_eval_status_text(card, "extra", nil, nil, nil, {
                message = shout_text("lovely_primal_groudon_ex", "断崖之剑！"),
                colour = G.C.MULT,
            })
        end
        if context.final_scoring_step and not context.blueprint then
            if other_primal_present() then
                hand_chips = 1
                mult = 1
                return
            end
            local m = mult or 1
            mult = m * m * m
            if not ultra_present() then hand_chips = 1 end
            card:juice_up(0.3, 0.4)
        end
    end,
}

return {
    name = "PrimalGroudonCard",
    enabled = true,
    list = { primal_groudon },
    family = {
        { key = "groudon", center = { "j_agar_groudon", "j_poke_groudon" } },
        { key = "primal_groudon" },
    },
}
