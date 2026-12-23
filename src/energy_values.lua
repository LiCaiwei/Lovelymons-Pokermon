local FRACTIONS = {
    per = 0.3,
    mult_per = 0.4,
    mult_per_rank = 0.4,
    per_gap = 0.4,
    x_per = 0.2,
    x_per_gap = 1 / 3,
    x_per_lower = 0.2,
    x_per_two = 0.2,
    x_mult = 0.2,
    xmult = 0.2,
    x_same = 0.2,
    x_flush = 0.2,
    bonus = 0.4,
    bonus_chips = 0.3,
    bonus_mult = 0.4,
    bonus_x = 0.2,
    x_high = 0.2,
    round_mult = 0.4,
    perma_gain = 0.3,
    per_card = 0.3,
    boost = 0.3,
    -- Cramorant prey bonuses use the same base rates as chips, mult and money.
    basic = 0.3,
    fish = 0.3,
    fish_mult = 0.4,
    cash = 0.3,
    pika_xmult = 0.2,
    xgain = 0.2,
    x_round = 0.05,
    all_stone_bonus = 0.3,
    base_chips = 0.3,
    chip_gain = 0.3,
    chips_mod = 0.2,
    diff_per = 0.3,
    dollars = 0.3,
    equal_rate = 0.2,
    high_mult = 0.4,
    interest_per = 0.3,
    less_per = 0.3,
    low_chips = 0.3,
    mult_gain = 0.4,
    parity_chips = 0.3,
    payout = 0.3,
    perma_mult = 0.4,
    x_per_energy = 0.2,
    x_per_rank = 0.2,
    x_per_same = 0.2,
    xmult_gain = 0.2,
    xmult_hand = 0.2,
    x_per_hit = 0.2,
    x_step = 0.2,
    x_bonus = 0.2,
    per_evo = 0.2,
}

-- Repeated X factors use escale = 0.25 (20% * 0.25 = 5%, like Xmult_multi).
-- Keep fractional gains intact for split Colorless charges and evolution.
local INT_FIELDS = {
    basic = true,
    fish = true,
    fish_mult = true,
    cash = true,
    mult_per = true,
    per_gap = true,
    bonus_chips = true,
    bonus_mult = true,
    perma_gain = true,
    per_card = true,
    boost = true,
    round_mult = true,
    all_stone_bonus = true,
    chip_gain = true,
    chips_mod = true,
    diff_per = true,
    dollars = true,
    high_mult = true,
    less_per = true,
    low_chips = true,
    mult_gain = true,
    payout = true,
    perma_mult = true,
}

local DECIMAL_FIELDS = {
    equal_rate = true,
    more_rate = true,
    share = true,
    x_per_lower = true,
    x_per_rank = true,
    x_per_same = true,
    xmult_gain = true,
    xmult_hand = true,
}

if pokermon and pokermon.energy and pokermon.energy.values then
    for field, value in pairs(FRACTIONS) do
        if pokermon.energy.values[field] == nil then
            pokermon.energy.values[field] = value
        end
    end

    if not _G.__lovely_partner_energy_guard and pokermon.energy.energize then
        _G.__lovely_partner_energy_guard = true
        local original_energize = pokermon.energy.energize
        pokermon.energy.energize = function(card, etype, evolving, silent, amount, center)
            local c = card and card.config and card.config.center
            if c and (c.key == "j_lovely_partner_eevee" or c.name == "partner_eevee") then
                local extra = card.ability and card.ability.extra
                if type(extra) == "table" then
                    local before = {}
                    for k, v in pairs(extra) do
                        if k ~= "per_evo" then before[k] = v end
                    end
                    local result = original_energize(card, etype, evolving, silent, amount, center)
                    for k, v in pairs(extra) do
                        if k ~= "per_evo" and before[k] == nil then extra[k] = nil end
                    end
                    for k, v in pairs(before) do
                        if k ~= "per_evo" then extra[k] = v end
                    end
                    return result
                end
            end
            return original_energize(card, etype, evolving, silent, amount, center)
        end
    end

    if not _G.__lovely_zapdos_energy_guard and pokermon.energy.energize then
        _G.__lovely_zapdos_energy_guard = true
        local original_energize = pokermon.energy.energize
        pokermon.energy.energize = function(card, etype, evolving, silent, amount, center)
            local c = card and card.config and card.config.center
            if c and c.key == "j_lovely_galarian_zapdos" then
                local extra = card.ability and card.ability.extra
                local step = pokermon.energy.values.money_mod
                pokermon.energy.values.money_mod = 0
                local ok, err = pcall(original_energize, card, etype, evolving, silent, amount, center)
                pokermon.energy.values.money_mod = step
                if type(extra) == "table" then extra.money_mod = 2 end
                if card.ability then card.ability.money_mod_frac = nil end
                if not ok then error(err) end
                return
            end
            return original_energize(card, etype, evolving, silent, amount, center)
        end
    end

    if not _G.__lovely_energy_round then
        _G.__lovely_energy_round = true
        local original_round = pokermon.energy.round_value
        pokermon.energy.round_value = function(value, field)
            if INT_FIELDS[field] then
                return math.ceil(value), nil
            end
            if DECIMAL_FIELDS[field] then
                return math.floor(value * 100 + 0.5) / 100, nil
            end
            return original_round(value, field)
        end
    end
end

return { enabled = true }