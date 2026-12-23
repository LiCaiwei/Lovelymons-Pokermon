-- Resolve these families at lookup time, after optional mods register their centers.
local rotom_group = {
    "j_poke_rotom", "j_poke_rotomh", "j_poke_rotomw", "j_poke_rotomf",
    "j_poke_rotomfan", "j_poke_rotomm", "j_lovely_rotomstereo",
    "c_poke_oven", "c_poke_washing_machine", "c_poke_fridge",
    "c_poke_fan", "c_poke_lawn_mower", "c_lovely_stereo",
}
local dex_groups = {
    { "j_lovely_orthworm", "j_lovely_substitute", "j_lovely_orthworm_tail" },
    { "j_agar_palkia", "j_lovely_palkia_origin" },
    { "j_poke_drilbur", "j_poke_excadrill", "j_lovely_mega_excadrill" },
    { "j_nacho_wimpod", "j_nacho_golisopod", "j_lovely_mega_golisopod" },
    { "j_Gem_milcery", "j_Gem_alcremie", "j_Gem_alcremie_berry", "j_Gem_alcremie_love",
      "j_Gem_alcremie_star", "j_Gem_alcremie_clover", "j_Gem_alcremie_flower",
      "j_Gem_alcremie_ribbon", "j_lovely_alcremiepop" },
    rotom_group,
}
local dex_by_key = {}
for _, group in ipairs(dex_groups) do
    for _, key in ipairs(group) do dex_by_key[key] = group end
end

local PREFIXES = { "mega_", "gmax_", "hisuian_", "alolan_", "galarian_", "paldean_" }
local SUFFIXES = { "_origin", "_eternal", "_ash" }

local function base_of(name)
    for _, p in ipairs(PREFIXES) do
        if #name > #p and name:sub(1, #p) == p then
            return name:sub(#p + 1), true
        end
    end
    for _, s in ipairs(SUFFIXES) do
        if #name > #s and name:sub(-#s) == s then
            return name:sub(1, #name - #s), true
        end
    end
    return name, false
end

local function mod_prefix(key)
    return key:match("^j_([%a%d]+)_")
end

local counter = {}
local siblings = {}
local order = {}

local function pick(list)
    if not list or #list == 0 then return nil end
    local best, best_rank = nil, 99
    for _, key in ipairs(list) do
        local p = mod_prefix(key)
        local rank = 50
        if p == "poke" then rank = 1
        elseif p == "sonfive" then rank = 2
        elseif p == "agar" then rank = 3
        elseif p == "Gem" then rank = 4 end
        if rank < best_rank then
            best, best_rank = key, rank
        end
    end
    return best
end

local function scan()
    local by_name = {}
    for key, center in pairs(G.P_CENTERS or {}) do
        if type(key) == "string" and key:sub(1, 2) == "j_" and key:sub(1, 9) ~= "j_lovely_"
            and center.set == "Joker" and center.name then
            by_name[center.name] = by_name[center.name] or {}
            by_name[center.name][#by_name[center.name] + 1] = key
        end
    end
    for key, center in pairs(G.P_CENTERS or {}) do
        if type(key) == "string" and key:sub(1, 9) == "j_lovely_" and center.set == "Joker" then
            local name = center.name
            if name then
                local base, is_variant = base_of(name)
                local target = pick(by_name[name])
                if not target and is_variant then target = pick(by_name[base]) end
                if target and target ~= key then
                    local bare = target:gsub("^j_[%a%d]+_", "")
                    counter[name] = { key = target, base = bare, prefix = mod_prefix(target) }
                    siblings[bare] = siblings[bare] or {}
                    siblings[bare][#siblings[bare] + 1] = key
                    order[#order + 1] = { key = key, bare = bare }
                end
            end
        end
    end
    table.sort(order, function(a, b) return a.key < b.key end)
end

scan()

if pokermon and pokermon.dex_numbers then
    for _, entry in ipairs(order) do
        local name = entry.key:gsub("^j_lovely_", "")
        if not pokermon.dex_numbers[name] then
            local base_number = pokermon.dex_numbers[entry.bare]
            if base_number then
                local offset = 0.1
                for _, v in ipairs(siblings[entry.bare] or {}) do
                    if v == entry.key then break end
                    offset = offset + 0.1
                end
                pokermon.dex_numbers[name] = base_number + offset
            end
        end
    end
    local dex = pokermon.dex_numbers
    if not dex["mega_floette"] then
        if dex["mega_floette_eternal"] then
            dex["mega_floette"] = dex["mega_floette_eternal"]
        elseif dex["floette_eternal"] then
            dex["mega_floette"] = dex["floette_eternal"] + 0.1
        end
    end
    if dex["basculegion"] and not dex["basculegion_f"] then
        dex["basculegion_f"] = dex["basculegion"] + 0.1
    end
    if dex["necrozma"] then
        if not dex["necrozma_dusk_mane"] then dex["necrozma_dusk_mane"] = dex["necrozma"] + 0.1 end
        if not dex["necrozma_dawn_wings"] then dex["necrozma_dawn_wings"] = dex["necrozma"] + 0.2 end
        if not dex["necrozma_ultra"] then dex["necrozma_ultra"] = dex["necrozma"] + 0.3 end
    end
end

for _, key in ipairs({
    "j_lovely_rotomstereo",
    "j_lovely_alcremiepop",
}) do
    local center = (G.P_CENTERS and G.P_CENTERS[key]) or (SMODS.Centers and SMODS.Centers[key])
    if center then
        center.no_collection = true
        center.lovely_hide_collection = true
    end
end

if pokermon and pokermon.get_family_keys and not _G.lovely_dex_link_hook then
    _G.lovely_dex_link_hook = true
    -- Pokermon checks this flag before allowing a consumable to open its family.
    for _, key in ipairs(rotom_group) do
        if key:sub(1, 2) == "c_" then
            local item = (SMODS.Centers and SMODS.Centers[key]) or (G.P_CENTERS and G.P_CENTERS[key])
            if item then item.poke_multi_item = true end
        end
    end
    local prev = pokermon.get_family_keys
    pokermon.get_family_keys = function(card)
        local keys = prev(card)
        if type(keys) ~= "table" or not G.P_CENTERS then return keys end
        local center = card and card.config and card.config.center
        if not center or not center.name then return keys end
        local group = dex_by_key[center.key]
        if group == rotom_group then
            -- Use Pokermon's original family, including other mods' entries and order.
            local base = G.P_CENTERS.j_poke_rotom
            if base and (center.poke_multi_item or center.key == "j_lovely_rotomstereo") then
                keys = prev({ config = { center = base, center_key = base.key } })
            end
            local out, first_item = {}, nil
            for _, entry in ipairs(keys) do
                local key = type(entry) == "table" and entry.key or entry
                if G.P_CENTERS[key] and key ~= "j_lovely_rotomstereo" and key ~= "c_lovely_stereo" then
                    if not first_item and key:sub(1, 2) == "c_" then first_item = #out + 1 end
                    out[#out + 1] = entry
                end
            end
            if G.P_CENTERS.j_lovely_rotomstereo then
                table.insert(out, first_item or (#out + 1), "j_lovely_rotomstereo")
            end
            if G.P_CENTERS.c_lovely_stereo then out[#out + 1] = "c_lovely_stereo" end
            if #out > 0 then return out end
        elseif group then
            local merged, included = {}, {}
            for _, key in ipairs(group) do
                if G.P_CENTERS[key] then
                    merged[#merged + 1] = key
                    included[key] = true
                end
            end
            -- Preserve extra entries from the original family, including items and forms.
            for _, entry in ipairs(keys) do
                local key = type(entry) == "table" and entry.key or entry
                if G.P_CENTERS[key] and (not included[key] or (type(entry) == "table" and entry.form)) then
                    merged[#merged + 1] = entry
                    included[key] = true
                end
            end
            if #merged > 0 then return merged end
        end
        local name = center.name
        local seen = {}
        local out = {}
        for _, k in ipairs(keys) do
            local kk = type(k) == "table" and k.key or k
            local form = type(k) == "table" and k.form or nil
            local id = kk and (kk .. "\0" .. tostring(form)) or nil
            if id and not seen[id] then
                seen[id] = true
                out[#out + 1] = k
            end
        end
        local function push_key(k)
            if G.P_CENTERS[k] and not seen[k] then
                seen[k] = true
                out[#out + 1] = k
            end
        end
        local link = counter[name]
        if link then
            push_key(link.key)
            for _, member in ipairs(pokermon.get_family_list(link.base) or {}) do
                local mk = type(member) == "table" and member.key or member
                if mk then push_key("j_" .. link.prefix .. "_" .. mk) end
            end
        end
        for _, k in ipairs(siblings[name] or {}) do
            push_key(k)
        end
        return out
    end
end

SMODS.current_mod.lovely_dex_links = { counter = counter, siblings = siblings }

return { name = "DexLinks", enabled = true, list = {} }