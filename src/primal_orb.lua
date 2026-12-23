local KIND = {
    kyogre = {
        base = "kyogre",
        primal = "primal_kyogre",
        primal_key = "j_lovely_primal_kyogre",
        orb = "c_lovely_blueorb",
    },
    groudon = {
        base = "groudon",
        primal = "primal_groudon",
        primal_key = "j_lovely_primal_groudon",
        orb = "c_lovely_redorb",
    },
    palkia = {
        base = "palkia",
        primal = "palkia_origin",
        primal_key = "j_lovely_palkia_origin",
        orb = "c_lovely_lustrousglobe",
    },
    giratina = {
        base = "giratina",
        primal = "giratina_origin",
        primal_key = "j_lovely_giratina_origin",
        orb = "c_lovely_griseouscore",
    },
}

local function center_text(j)
    local c = j and j.config and j.config.center
    return tostring((c and c.name) or "") .. " " .. tostring((c and c.key) or "")
end

local function is_primal(j)
    local t = center_text(j):lower()
    return t:find("primal", 1, true) ~= nil or t:find("origin", 1, true) ~= nil
end

local function valid_joker(j)
    return j and not j.debuff and not j.gone and not j.removed
        and not j.getting_sliced and j.area == G.jokers
end

local function is_kind(j, kind)
    if is_primal(j) then return false end
    local want = KIND[kind].base
    return center_text(j):lower():find(want, 1, true) ~= nil
end

local function find_kind(kind)
    for _, j in ipairs((G.jokers and G.jokers.cards) or {}) do
        if valid_joker(j) and is_kind(j, kind) then return j end
    end
    return nil
end

local function find_primal(kind)
    for _, j in ipairs((G.jokers and G.jokers.cards) or {}) do
        if valid_joker(j) and is_primal(j)
            and center_text(j):lower():find(KIND[kind].base, 1, true) then return j end
    end
    return nil
end

local function has_any(kind)
    return (find_kind(kind) or find_primal(kind)) ~= nil
end

local function can_spawn(kind)
    return has_any(kind)
end

local function orb_key_for_pool()
    local pool = {}
    if can_spawn("kyogre") then pool[#pool + 1] = KIND.kyogre.orb end
    if can_spawn("groudon") then pool[#pool + 1] = KIND.groudon.orb end
    if #pool == 0 then return nil end
    return pool[math.floor(pseudorandom(pseudoseed("lovely_orb_pick")) * #pool) + 1]
end

local function by_unique(val)
    for _, j in ipairs((G.jokers and G.jokers.cards) or {}) do
        if j.unique_val == val then return j end
    end
end

local function used_on(card)
    local extra = card and card.ability and card.ability.extra
    local val = extra and extra.used_on
    local j = val and by_unique(val)
    if not j then
        if extra then extra.used_on = nil end
        return nil
    end
    return j
end

local function pick_target(kind)
    for _, j in ipairs((G.jokers and G.jokers.cards) or {}) do
        if is_kind(j, kind) then return j end
    end
end

local function back_key(kind, target)
    local extra = target.ability and target.ability.extra
    local back = extra and extra.lovely_orb_base
    if back and G.P_CENTERS[back] then return back end
    -- Some older saves stored the short species name ("kyogre", etc.)
    -- instead of the full Joker key.  pokermon.evolve expects the full key;
    -- resolve it against whichever provider supplied the base Pokémon.
    local short = tostring(back or KIND[kind].base):lower()
    local candidates = { "j_agar_" .. short, "j_poke_" .. short,
        "j_lovely_" .. short }
    for _, key in ipairs(candidates) do
        if G.P_CENTERS[key] then return key end
    end
    for key, center in pairs(G.P_CENTERS or {}) do
        local k = tostring(key):lower()
        local name = tostring(center.name or ""):lower()
        if (k:find(short, 1, true) or name == short)
            and not k:find("primal", 1, true)
            and not k:find("origin", 1, true)
            and (k:sub(1, 2) == "j_") then
            return key
        end
    end
    return nil
end

local function revert(kind, target)
    if not target then return end
    local key = back_key(kind, target)
    if not key then return end
    pokermon.evolve(target, key)
    if target.ability and target.ability.extra then target.ability.extra.lovely_orb_base = nil end
end

local function make_orb(kind, key, pos, title, lines, artist, dependencies)
    local def = {
        key = key,
        set = "Spectral",
        hidden = true, soul_set = "poke_item", soul_rate = 0.005,
        saveable = true,
        atlas = "consumables",
        pos = pos,
        cost = 4,
        artist = artist,
        config = { extra = { usable = true, used_on = nil, used_on__ID = nil } },
        loc_txt = { name = title, text = lines },
        loc_vars = function(self, info_queue, card)
            if used_on(card) then return { key = self.key .. "_active" } end
        end,
        can_use = function(self, card)
            if not card.ability.extra.usable then return false end
            local target = used_on(card)
            if target then
                local hl = G.jokers and G.jokers.highlighted and G.jokers.highlighted[1]
                return not hl or hl == target
            end
            return pick_target(kind) ~= nil or find_primal(kind) ~= nil
        end,
        use = function(self, card, area, copier)
            local target = used_on(card)
            if target then
                revert(kind, target)
                card.ability.extra.used_on = nil
                card.ability.extra.used_on__ID = nil
            else
                local orphan = find_primal(kind)
                if orphan then
                    revert(kind, orphan)
                    card.ability.extra.used_on = nil
                    card.ability.extra.used_on__ID = nil
                    card.ability.extra.usable = false
                    return
                end
                local t = pick_target(kind)
                if not t then return end
                t.ability.extra = t.ability.extra or {}
                t.ability.extra.lovely_orb_base = t.config.center.key
                pokermon.evolve(t, KIND[kind].primal_key)
                card.ability.extra.used_on = t.unique_val
                card.ability.extra.used_on__ID = t.unique_val__saved_ID or t.ID
            end
            card.ability.extra.usable = false
        end,
        keep_on_use = function(self, card)
            return true
        end,
        remove_from_deck = function(self, card, from_debuff)
            local target = used_on(card)
            if not target then return end
            revert(kind, target)
            card.ability.extra.used_on = nil
            card.ability.extra.used_on__ID = nil
        end,
        load = function(self, card, card_table, other_card)
            local extra = card_table and card_table.ability and card_table.ability.extra
            local id = extra and extra.used_on__ID
            if id and G.ID and G.ID <= id then G.ID = id + 1 end
        end,
        calculate = function(self, card, context)
            if context.end_of_round and context.game_over == false and context.main_eval then
                card.ability.extra.usable = true
            end
        end,
        in_pool = function(self)
            return find_kind(kind) ~= nil
        end,
    }
    if dependencies == false then
        -- Giratina's Griseous Core is Lovemons-original and has no Agarmons dependency.
        def.dependencies = nil
    else
        def.dependencies = dependencies or { "Agarmons" }
    end
    return SMODS.Consumable(def)
end

make_orb("kyogre", "blueorb", { x = 0, y = 0 }, "靛蓝色宝珠", {
    "让持有的{C:attention}盖欧卡{}在",
    "{C:attention}原始回归{}与普通形态间切换",
    "{C:inactive}(每回合可用一次)",
}, "Agarpain")

make_orb("groudon", "redorb", { x = 1, y = 0 }, "朱红色宝珠", {
    "让持有的{C:attention}固拉多{}在",
    "{C:attention}原始回归{}与普通形态间切换",
    "{C:inactive}(每回合可用一次)",
}, "Agarpain")

make_orb("palkia", "lustrousglobe", { x = 2, y = 0 }, "大白宝玉", {
    "将{C:attention}帕路奇亚{}变为{C:attention}起源{}形态",
    "{C:inactive,s:0.8}(每回合仅可使用一次)",
}, "Agarpain")

make_orb("giratina", "griseouscore", { x = 3, y = 0 }, "大白金宝玉", {
    "将{C:attention}骑拉帝纳{}变为{C:attention}起源{}形态",
    "{C:inactive,s:0.8}(每回合仅可使用一次)",
}, "Licaiwei", false)

-- An owned copy excludes this consumable even when Showman allows duplicates.
local function available_unowned(self)
    for _, held in ipairs(G.consumeables and G.consumeables.cards or {}) do
        if held.config.center.key == self.key then return false end
    end
    return true
end

SMODS.Consumable {
    key = "sitrusberry",
    saveable = true,
    artist = "Licaiwei",
    in_pool = available_unowned,
    set = "poke_item",
    atlas = "consumables",
    pos = { x = 4, y = 0 },
    cost = 3,
    can_use = function() return false end,
}

-- The score is final here, but end_round has not run yet.
local update_new_round = Game.update_new_round
function Game:update_new_round(dt)
    local game = G.GAME
    local round = game.current_round
    if not G.STATE_COMPLETE and game.blind.in_blind and round.hands_left == 0
        and round.hands_played > 0 and game.chips < game.blind.chips then
        for _, berry in ipairs(G.consumeables.cards) do
            if berry.config.center.key == "c_lovely_sitrusberry"
                and not berry.debuff and not berry.getting_sliced and not berry.lovely_consumed then
                berry.lovely_consumed = true
                berry:start_dissolve()
                ease_hands_played(1, true)
                G.STATE = G.STATES.DRAW_TO_HAND
                G.STATE_COMPLETE = false
                return
            end
        end
    end
    return update_new_round(self, dt)
end

local function hisuian_taken()
    local taken = {}
    local seen = (G.GAME and G.GAME.lovely_strangeball_seen) or {}
    for k in pairs(seen) do taken[k] = true end
    for _, c in ipairs((G.jokers and G.jokers.cards) or {}) do
        local center = c.config and c.config.center
        if center and center.name then taken[center.name] = true end
    end
    return taken
end

local hisui_root = {
    wyrdeer = "stantler",
    kleavor = "scyther",
    ursaluna = "ursaluna",
    basculegion = "basculin",
    sneasler = "sneasel",
    overqwil = "qwilfish",
    enamorus = "enamorus",
}

local hisui_extra_bases = {
    teddiursa = true,
}

local hisui_blocked = {
    zorua = true,
    zoroark = true,
}

local function hisui_key_ok(k)
    -- A banned forced key falls back to the unrestricted Joker pool.
    return string.sub(k, 1, 2) == "j_"
        and not (G.GAME.banned_keys and G.GAME.banned_keys[k])
end

local function hisuian_names()
    local names = {}
    for name in pairs(hisui_extra_bases) do names[name] = true end
    for k, v in pairs(G.P_CENTERS) do
        local name = v.name
        if type(name) == "string" then
            if string.find(k, "hisuian_", 1, true) or hisui_root[name] then
                local root = hisui_root[name] or name:gsub("^hisuian_", "")
                if root ~= "" then names[root] = true end
                names[name] = true
            end
        end
    end
    return names
end

local function hisuian_pool()
    local taken = hisuian_taken()
    local names = hisuian_names()
    local alt_roots = {}
    for k, v in pairs(G.P_CENTERS) do
        local name = v.name
        if type(name) == "string" and (string.find(k, "hisuian_", 1, true) or string.find(name, "^hisuian_")) then
            local root = name:gsub("^hisuian_", "")
            if root ~= "" and root ~= name then alt_roots[root] = true end
        end
    end
    local wanted = {}
    for root in pairs(names) do
        wanted[root] = true
        if pokermon and pokermon.get_family_list then
            for _, m in ipairs(pokermon.get_family_list(root) or {}) do
                local member = type(m) == "table" and m.name or m
                if type(member) == "string" then wanted[member] = true end
            end
        end
    end
    local list = {}
    for k, v in pairs(G.P_CENTERS) do
        local alt_blocked = alt_roots[v.name] == true and not string.find(v.name, "^hisuian_")
        if v.set == "Joker" and v.ptype and v.stage == "Basic"
            and v.name ~= "rotomdex" and not string.find(k, "rotomdex", 1, true)
            and wanted[v.name] and not taken[v.name] and not alt_blocked
            and not hisui_blocked[v.name] and hisui_key_ok(k) then
            list[#list + 1] = k
        end
    end
    table.sort(list)
    return list
end

SMODS.Consumable {
    key = "strangeball",
    artist = "Licaiwei",
    set = "Spectral",
    pokeball = true, unlocked = true, discovered = true,
    hidden = true, soul_set = "poke_item", soul_rate = 0.008,
    atlas = "consumables",
    pos = { x = 6, y = 0 },
    cost = 4,
    can_use = function(self, card)
        if #G.jokers.cards >= G.jokers.config.card_limit then return false end
        return #hisuian_pool() > 0
    end,
    use = function(self, card, area, copier)
        local list = hisuian_pool()
        if #list == 0 then return end
        while #list > 0 do
            local key = pseudorandom_element(list, pseudoseed("lovely_strangeball"))
            local args = {set = "Joker", key = key, area = G.jokers}
            local created = SMODS.create_card(args)
            local center = created and created.config and created.config.center
            if center and center.key == key and center.stage == "Basic" and hisui_key_ok(key) then
                SMODS.add_to_deck(created, args)
                G.GAME.lovely_strangeball_seen = G.GAME.lovely_strangeball_seen or {}
                G.GAME.lovely_strangeball_seen[center.name or key] = true
                return
            end
            print("[Lovemon] Strange Ball rejected " .. tostring(center and center.key) .. " for " .. key)
            if created then created:remove() end
            for i, candidate in ipairs(list) do
                if candidate == key then table.remove(list, i) break end
            end
        end
    end,
}

SMODS.Consumable {
    key = "dollstage",
    artist = "Licaiwei",
    set = "Spectral",
    saveable = true,
    in_pool = function(self)
        if not available_unowned(self) then return false end
        if G.STATES.SPECTRAL_PACK and G.STATE == G.STATES.SPECTRAL_PACK then return true end
        local pack = SMODS.OPENED_BOOSTER
        return G.STATE == G.STATES.SMODS_BOOSTER_OPENED and pack and pack.config
            and pack.config.center.kind == "Spectral" or false
    end,
    atlas = "consumables",
    pos = { x = 7, y = 0 },
    cost = 4,
    can_use = function(self, card)
        local blind = G.GAME.blind
        return G.STATE == G.STATES.SELECTING_HAND and blind and blind.in_blind
            and not blind.boss and G.GAME.blind_on_deck ~= "Boss"
            and not G.GAME.lovely_doll_pending
    end,
    use = function(self, card, area, copier)
        local blind = G.GAME.blind
        if not blind or not blind.in_blind or blind.boss or G.GAME.blind_on_deck == "Boss" then return end
        pokermon.set_spoon_item(card)
        G.GAME.lovely_doll_pending = true
    end,
}

-- use_card restores SELECTING_HAND after its animation. Wait for that restore.
local update_selecting_hand = Game.update_selecting_hand
function Game:update_selecting_hand(dt)
    local game = G.GAME
    if game.lovely_doll_pending then
        game.lovely_doll_pending = nil
        if game.blind.in_blind and not game.blind.boss and game.blind_on_deck ~= "Boss" then
            game.lovely_doll_round = game.round
            game.chips = game.blind.chips
            G.STATE = G.STATES.NEW_ROUND
            G.STATE_COMPLETE = false
            return
        end
    end
    return update_selecting_hand(self, dt)
end

-- Keep defeat, evolution and round cleanup. The bottom row sets the actual payout.
local add_eval_row = add_round_eval_row
function add_round_eval_row(row)
    local game = G.GAME
    if game and game.lovely_doll_round and game.lovely_doll_round == game.round then
        if row.name ~= "blind1" and row.name ~= "bottom" then return end
        row.dollars = 0
        if row.name == "bottom" then game.lovely_doll_round = nil end
    end
    return add_eval_row(row)
end

if SMODS and SMODS.create_card and not SMODS.lovely_orb_hook then
    SMODS.lovely_orb_hook = true
    local orig_create = SMODS.create_card
    SMODS.create_card = function(t)
        if t and t.set == "poke_item" and not t.key and t.area == G.pack_cards then
            local key = orb_key_for_pool()
            if key and pseudorandom(pseudoseed("lovely_orb_item")) < 0.03 then
                return orig_create { set = "Spectral", key = key, area = t.area }
            end
        end
        return orig_create(t)
    end
end

if create_card and not lovely_orb_spectral_hook then
    lovely_orb_spectral_hook = true
    local orig_cc = create_card
    create_card = function(_type, _area, legendary, _rarity, skip_materialize, soulable, forced_key, key_append)
        if _type == "Spectral" and not forced_key and _area == G.pack_cards then
            local key = orb_key_for_pool()
            if key and pseudorandom(pseudoseed("lovely_orb_spectral")) < 0.03 then
                return orig_cc("Spectral", _area, nil, nil, skip_materialize, soulable, key, key_append)
            end
        end
        return orig_cc(_type, _area, legendary, _rarity, skip_materialize, soulable, forced_key, key_append)
    end
end

return { name = "PrimalOrb", enabled = true, list = {} }
