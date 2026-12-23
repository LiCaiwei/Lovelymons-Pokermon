local function bird_present()
    for _, j in ipairs(G.jokers and G.jokers.cards or {}) do
        if j.config.center.key == "j_lovely_cramorant" and not j.gone and not j.removed and not j.getting_sliced then
            return true
        end
    end
    return false
end

-- Transformation calls evolve directly without checking the level timer.
local evolve = pokermon.evolve
pokermon.evolve = function(card, target, ...)
    if card and card.config and card.config.center and card.config.center.key == "j_lovely_arrokuda"
        and target == "j_lovely_barraskewda" and bird_present() then return end
    return evolve(card, target, ...)
end

local arrokuda = {
    name = "arrokuda",
    designer = "Licaiwei&Hans",
    config = { extra = { chips = 40, face_mult = 2, rounds = 5 } },
    rarity = 1,
    cost = 4,
    gen = 8,
    stage = "Basic",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = true,
    eternal_compat = true,
    attributes = { "chips", "condition", "round_evo" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        local chips = e.chips or 40
        local face = math.ceil(chips * (e.face_mult or 2))
        if bird_present() then
            info_queue[#info_queue+1] = {set="Other", key="lovely_cramorant_prey"}
        end
        return { vars = { chips, face, e.rounds or 5 } }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            local e = card.ability.extra
            local played = context.full_hand or {}
            if #played == 1 then
                local id = played[1]:get_id()
                local face = id == 11 or id == 12 or id == 13
                if face then
                    return { chips = math.ceil((e.chips or 40) * (e.face_mult or 2)) }
                end
                return { chips = e.chips or 40 }
            end
        end
        if bird_present() then return end
        return pokermon.level_evo(self, card, context, "j_lovely_barraskewda")
    end,
}

local barraskewda = {
    name = "barraskewda",
    designer = "Licaiwei&Hans",
    config = { extra = { Xmult = 2 } },
    rarity = 2,
    cost = 6,
    gen = 8,
    stage = "One",
    ptype = "Water",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    attributes = { "xmult", "condition" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        return { vars = { e.Xmult or 2 } }
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.joker_main then
            local played = context.full_hand or {}
            if #played == 1 then
                return { x_mult = e.Xmult or 2 }
            end
        end
    end,
}

return {
    name = "Arrokuda Family",
    enabled = true,
    list = { arrokuda, barraskewda },
}
