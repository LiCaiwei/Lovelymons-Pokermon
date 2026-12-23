local function fmt(v)
    local s = string.format("%.2f", (v or 0) + 1e-9)
    return (s:gsub("0+$", ""):gsub("%.$", ""))
end

local function has_steel(cards)
    for _, c in ipairs(cards or {}) do
        if SMODS.has_enhancement(c, "m_steel") then return true end
    end
    return false
end

local iron_thorns = {
    dependencies = { "GemPokermon" },
    name = "iron_thorns",
    designer = "Licaiwei&Hans",
    config = { extra = { chips = 0, chips_mod = 15, Xmult = 1, Xmult_mod = 0.5 } },
    rarity = "Gem_future_paradox",
    cost = 15,
    gen = 9,
    stage = "Paradox",
    ptype = "Lightning",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "chips", "xmult" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        local d = self.config.extra
        return { vars = {
            fmt(e.chips or d.chips),
            fmt(e.chips_mod or d.chips_mod),
            fmt(e.Xmult_mod or d.Xmult_mod),
            fmt(e.Xmult or d.Xmult),
        } }
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local d = self.config.extra
        e.chips = e.chips or d.chips
        e.chips_mod = e.chips_mod or d.chips_mod
        e.Xmult = e.Xmult or d.Xmult
        e.Xmult_mod = e.Xmult_mod or d.Xmult_mod

        if context.before and not context.blueprint and context.scoring_name == "Full House" then
            local scored = context.scoring_hand or {}
            if #scored > 0 then
                e.chips = e.chips + e.chips_mod * #scored
                if has_steel(scored) then
                    e.Xmult = e.Xmult + e.Xmult_mod
                    return {
                        message = localize("k_upgrade_ex"),
                        colour = G.C.XMULT,
                        card = card,
                    }
                end
                return {
                    message = localize("k_upgrade_ex"),
                    colour = G.C.CHIPS,
                    card = card,
                }
            end
        end

        if context.joker_main and not context.blueprint then
            if (e.chips or 0) > 0 or (e.Xmult or 1) > 1 then
                return {
                    chips = e.chips,
                    x_mult = e.Xmult,
                    message = localize { type = "variable", key = "a_chips", vars = { e.chips } },
                    colour = G.C.CHIPS,
                }
            end
        end
    end,
}

return {
    name = "IronThornsCard",
    enabled = true,
    list = { iron_thorns },
}
