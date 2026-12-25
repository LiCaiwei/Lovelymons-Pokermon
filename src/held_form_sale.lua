-- Revert the Pokemon linked to a sold reusable evolution item.
-- The upstream Mega Stone normally relies on remove_from_deck; a Dynamax
-- Band has no corresponding removal callback. The sell path covers both.
local items = {
    c_poke_megastone = { field = "used_on", rarity = "poke_mega" },
    c_agar_dynamaxband = { field = "target", rarity = "agar_gmax" },
}

local function center_of(card)
    return card and card.config and card.config.center
end

local function extra_of(card)
    local e = card and card.ability and card.ability.extra
    return type(e) == "table" and e or nil
end

local function bound_target(e, spec)
    if not e then return end
    local unique, saved_id = e[spec.field], e[spec.field .. "__ID"]
    if unique == nil or unique == false then return end
    local fallback
    for _, joker in ipairs((G.jokers and G.jokers.cards) or {}) do
        if center_of(joker) and not joker.gone and not joker.removed and not joker.getting_sliced then
            if joker.unique_val == unique then return joker end
            if saved_id and (joker.unique_val__saved_ID or joker.ID) == saved_id then fallback = joker end
        end
    end
    return fallback
end

local function is_form(card, spec)
    local c = center_of(card)
    return c and c.rarity == spec.rarity
end

local function valid_base(key, spec)
    local c = type(key) == "string" and G.P_CENTERS and G.P_CENTERS[key]
    return c and c.set == "Joker" and c.rarity ~= spec.rarity
end

local function base_key(target, e, spec)
    if e.lovely_bound_unique == e[spec.field] and valid_base(e.lovely_bound_base, spec) then
        return e.lovely_bound_base
    end
    -- Prefer the registered return path (including Lovelymons cross-mod Megas).
    if spec.rarity == "agar_gmax" and AG and AG.gmax and AG.gmax.get_base_key then
        local ok, key = pcall(AG.gmax.get_base_key, target)
        if ok and valid_base(key, spec) then return key end
    end
    if pokermon.get_previous_evo then
        local ok, key = pcall(pokermon.get_previous_evo, target, true)
        if ok and valid_base(key, spec) then return key end
    end
    -- Older or cross-prefix definitions may not resolve through the family API.
    -- Only accept an unambiguous reverse link to the exact current form.
    local c = center_of(target)
    local found
    for key, base in pairs(G.P_CENTERS or {}) do
        if valid_base(key, spec) then
            local forms = spec.rarity == "poke_mega" and base.megas or
                (spec.rarity == "agar_gmax" and base.gmax)
            if type(forms) == "string" then forms = {forms} end
            if type(forms) == "table" then
                for _, name in pairs(forms) do
                    if type(name) == "string" and name == c.name then
                        if found and found ~= key then return end
                        found = key
                    end
                end
            end
        end
    end
    return found
end

-- Remember the exact original center and saved target ID when the item is used.
-- Existing saves still work through the registered reverse-evolution mapping.
for key, spec in pairs(items) do
    local center = G.P_CENTERS and G.P_CENTERS[key]
    if center and type(center.use) == "function" and not center.lovely_held_form_use then
        center.lovely_held_form_use = true
        local raw_use, info = center.use, spec
        center.use = function(self, card, ...)
            local result = raw_use(self, card, ...)
            local e = extra_of(card)
            local target = bound_target(e, info)
            if target then
                e[info.field .. "__ID"] = target.unique_val__saved_ID or target.ID
                if not is_form(target, info) then
                    e.lovely_bound_base = center_of(target).key
                else
                    e.lovely_bound_base = base_key(target, e, info)
                end
                e.lovely_bound_unique = e[info.field]
            elseif e then
                e.lovely_bound_base, e.lovely_bound_unique, e[info.field .. "__ID"] = nil, nil, nil
            end
            return result
        end
    end
end

local function revert(target, e, spec)
    if not is_form(target, spec) then return false end
    local key = base_key(target, e, spec)
    if not key then return false end
    local giant = spec.rarity == "agar_gmax" and AG and AG.gmax
    local old_flag = giant and giant.evolving
    if giant then giant.evolving = true end
    -- Explicit item sale must also bypass Cinderace's automatic timer guard.
    -- Devolve, not evolve: don't randomize a return to the original form.
    local ok, err = pcall(pokermon.devolve, target, key, true)
    if giant then giant.evolving = old_flag end
    if not ok then
        print("[Lovelymons] held form sale: " .. tostring(err))
        return false
    end
    return center_of(target) and center_of(target).key == key
end

if Card and Card.sell_card and not _G.__lovely_held_form_sale then
    _G.__lovely_held_form_sale = true
    local raw_sell = Card.sell_card
    function Card:sell_card(...)
        local center = center_of(self)
        local spec = center and items[center.key]
        local e = spec and extra_of(self)
        local target = spec and self.area == G.consumeables and bound_target(e, spec)
        local result = raw_sell(self, ...)
        if target and revert(target, e, spec) then
            -- The delayed upstream removal callback must not evolve it again.
            e[spec.field], e[spec.field .. "__ID"], e.lovely_bound_base, e.lovely_bound_unique = nil, nil, nil, nil
        end
        return result
    end
end
