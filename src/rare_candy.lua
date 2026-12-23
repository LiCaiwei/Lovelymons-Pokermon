SMODS.Atlas{key = "rare_candy", path = "rare_candy.png", px = 71, py = 95}

local function countdown(joker)
    local center, extra = joker.config.center, joker.ability.extra
    if joker.debuff or not center.calculate or type(extra) ~= "table"
        or type(extra.rounds) ~= "number" or extra.rounds <= 0 then return false end
    for k, v in pairs(center.attributes or {}) do
        local tag = type(k) == "number" and v or k
        if v and (tag == "round_evo" or tag == "level_evo") then return true end
    end
    return false
end

local function target()
    return pokermon.find_leftmost_or_highlighted(function(joker)
        return pokermon.energy.can_apply_energy(joker, "Colorless") or countdown(joker)
    end)
end

SMODS.Consumable{
    key = "rare_candy", name = "rare_candy", set = "poke_item",
    atlas = "rare_candy", pos = {x = 0, y = 0}, cost = 4,
    unlocked = true, discovered = true, poke_always_unlocked = true,
    can_use = function() return not not target() end,
    use = function(self, card)
        local joker = target()
        if not joker then return end
        pokermon.set_spoon_item(card)
        play_sound("poke_energy_use", 1, 0.5)
        if pokermon.energy.can_apply_energy(joker, "Colorless") then
            pokermon.energy.modify(joker, "Colorless")
        end
        -- Only advance this Pokémon's evolution, without running a round end.
        if countdown(joker) then
            local effect = joker.config.center:calculate(joker, {evolution = true, cardarea = G.jokers})
            if effect then SMODS.calculate_effect(effect, joker) end
        end
    end,
}
