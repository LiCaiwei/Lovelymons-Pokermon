local starter_gens = _G.lovely_starter_gens

local starter_prefixes = { "j_lovely_", "j_poke_" }
local starter_names = {}
for _, gen in ipairs(starter_gens) do
    for _, name in ipairs(gen[2]) do starter_names[name] = true end
end

local function starter_key(name, allow_banned)
    if not (starter_names[name] and G and G.P_CENTERS) then return nil end
    local banned = G.GAME and G.GAME.banned_keys or {}
    local function eligible(key)
        local c = G.P_CENTERS[key]
        return c and c.set == "Joker" and c.name == name and (allow_banned or not banned[key])
    end
    for _, prefix in ipairs(starter_prefixes) do
        local key = prefix .. name
        if eligible(key) then return key end
    end
    local found = {}
    for key in pairs(G.P_CENTERS) do
        if key:match("^j_[%w_]+_" .. name .. "$") and eligible(key) then
            found[#found + 1] = key
        end
    end
    table.sort(found)
    return found[1]
end

local function available_gens()
    local out = {}
    for _, gen in ipairs(starter_gens) do
        local pool = {}
        for _, name in ipairs(gen[2]) do
            if starter_key(name) then
                pool[#pool + 1] = name
            end
        end
        if #pool > 0 then
            out[#out + 1] = { label = gen[1], pool = pool }
        end
    end
    return out
end

local function choose_generation()
    local gens = available_gens()
    if #gens == 0 then return {} end
    local gen = pseudorandom_element(gens, pseudoseed("lovely_starter_gen"))
    G.GAME.lovely_starter_pool = gen.pool
    G.GAME.lovely_starter_label = gen.label
    return gen.pool
end

local function starter_for_slot(index)
    -- Saved pools and boosted pack sizes can outlive the initial selection.
    -- Revalidate the whitelist rather than ever passing nil to create_card.
    local pool, seen = {}, {}
    for _, name in ipairs(G.GAME.lovely_starter_pool or {}) do
        if starter_key(name) and not seen[name] then
            pool[#pool + 1], seen[name] = name, true
        end
    end
    if #pool == 0 then
        pool = choose_generation()
        for _, name in ipairs(pool) do seen[name] = true end
    end
    local extra = {}
    for _, gen in ipairs(starter_gens) do
        for _, name in ipairs(gen[2]) do
            if starter_key(name) and not seen[name] then
                extra[#extra + 1], seen[name] = name, true
            end
        end
    end
    while #pool < index and #extra > 0 do
        local name = pseudorandom_element(extra, pseudoseed("lovely_starter_extra_" .. (#pool + 1)))
        pool[#pool + 1] = name
        for j, candidate in ipairs(extra) do
            if candidate == name then table.remove(extra, j) break end
        end
    end
    G.GAME.lovely_starter_pool = pool
    if #pool > 0 then
        return starter_key(pool[(index - 1) % #pool + 1])
    end

    -- A pack is not opened with an empty eligible pool. If every eligibility
    -- flag changes after opening, keep an exact registered starter rather
    -- than falling through to the game's unrelated random Joker pool.
    for _, gen in ipairs(starter_gens) do
        for _, name in ipairs(gen[2]) do
            local key = starter_key(name, true)
            if key then return key, true end
        end
    end
end

local function direct_starter_card(key)
    local area = G.pack_cards
    local center = G.P_CENTERS[key]
    return Card(area.T.x + area.T.w / 2, area.T.y, G.CARD_W, G.CARD_H,
        nil, center, {bypass_discovery_center = true, bypass_discovery_ui = true,
            bypass_back = G.GAME.selected_back and G.GAME.selected_back.pos})
end

local function apply_effects()
    if G.GAME.lovely_starter_applied then return end
    G.GAME.lovely_starter_applied = true
    local params = G.GAME.starting_params
    params.joker_slots = params.joker_slots + 1
    params.hands = params.hands - 1
    params.discards = params.discards - 1
end

local function make_pack_ui(title)
    if not G.pack_cards then
        local size = math.max(1, (SMODS.OPENED_BOOSTER and SMODS.OPENED_BOOSTER.ability.extra) or 3)
        G.pack_cards = CardArea(
            G.ROOM.T.x + 9 + G.hand.T.x, G.hand.T.y,
            math.max(1, math.min(size, 5)) * G.CARD_W * 1.1,
            1.05 * G.CARD_H,
            {
                card_limit = size,
                type = "consumeable",
                highlight_limit = 1,
                negative_info = true,
            }
        )
    end
    return { n = G.UIT.ROOT, config = { align = "tm", r = 0.15, colour = G.C.CLEAR, padding = 0.15 }, nodes = {
        { n = G.UIT.R, config = { align = "cl", colour = G.C.CLEAR, r = 0.15, padding = 0.1, minh = 2, shadow = true }, nodes = {
            { n = G.UIT.R, config = { align = "cm" }, nodes = {
                { n = G.UIT.C, config = { align = "cm", padding = 0.1 }, nodes = {
                    { n = G.UIT.C, config = { align = "cm", r = 0.2, colour = G.C.CLEAR, shadow = true }, nodes = {
                        { n = G.UIT.O, config = { object = G.pack_cards } },
                    } }
                } }
            } },
            { n = G.UIT.R, config = { align = "cm" }, nodes = {} },
            { n = G.UIT.R, config = { align = "tm" }, nodes = {
                { n = G.UIT.C, config = { align = "tm", padding = 0.05 }, nodes = {
                    UIBox_dyn_container({
                        { n = G.UIT.C, config = { align = "cm", padding = 0.05, minw = 4 }, nodes = {
                            { n = G.UIT.R, config = { align = "bm", padding = 0.05 }, nodes = {
                                { n = G.UIT.O, config = { object = DynaText({ string = title, colours = { G.C.WHITE }, shadow = true, rotate = true, bump = true, spacing = 2, scale = 0.7, maxw = 4, pop_in = 0.5 }) } }
                            } },
                            { n = G.UIT.R, config = { align = "bm", padding = 0.05 }, nodes = {
                                { n = G.UIT.O, config = { object = DynaText({ string = { localize("k_choose") .. " " }, colours = { G.C.WHITE }, shadow = true, rotate = true, bump = true, spacing = 2, scale = 0.5, pop_in = 0.7 }) } },
                                { n = G.UIT.O, config = { object = DynaText({ string = { { ref_table = G.GAME, ref_value = "pack_choices" } }, colours = { G.C.WHITE }, shadow = true, rotate = true, bump = true, spacing = 2, scale = 0.5, pop_in = 0.7 }) } }
                            } },
                        } },
                    }),
                } },
            } }
        } }
    } }
end

local function lovely_edition_type(e)
    if not e then return nil end
    if type(e) == "string" then return (e:gsub("^e_", "")) end
    if type(e) == "table" then
        local t = e.type or e.key
        if type(t) == "string" then return (t:gsub("^e_", "")) end
        for k, v in pairs(e) do
            if v == true and k ~= "type" and k ~= "key" then return k end
        end
    end
    return nil
end

local function lovely_starter_locked(card)
    return card ~= nil and card.ability ~= nil and card.ability.lovely_starter_lock == true
end

-- Keep the rolled edition and the visible sprite in sync. This is visual
-- only: never roll again or apply the edition's gameplay callback.
local function lovely_sync_starter_shiny(card)
    if not lovely_starter_locked(card) or lovely_edition_type(card.edition) ~= "poke_shiny" then return end
    if card.lovely_starter_syncing_shiny then return end

    local center = card.config and card.config.center
    local sprite = card.children and card.children.center
    local base = center and center.atlas
    if type(base) ~= "string" or not sprite or base:sub(-5) == "Shiny" then return end

    local shiny_key = base .. "Shiny"
    local shiny_atlas = SMODS.get_atlas(shiny_key)
    if not shiny_atlas then return end
    if sprite.atlas == shiny_atlas or (sprite.atlas and sprite.atlas.name == shiny_key) then return end

    -- Center definitions are shared, so restore the base even on errors.
    card.lovely_starter_syncing_shiny = true
    center.atlas = shiny_key
    local ok, err = pcall(card.set_sprites, card, center)
    center.atlas = base
    card.lovely_starter_syncing_shiny = nil
    if not ok then error(err, 0) end
end

local function lovely_is_virus_sticker(key)
    return type(key) == "string" and string.find(key, "pokerus", 1, true) ~= nil
end

local function lovely_clean_stickers(card)
    if not card or not card.ability then return end
    for sticker_key, sticker in pairs(SMODS.Stickers or {}) do
        if sticker_key ~= "eternal" and not lovely_is_virus_sticker(sticker_key) then
            -- Only remove stickers that are actually present. PokermonPlus's
            -- weakened callback deducts energy even when called with false.
            local active = card.ability[sticker_key] or (sticker_key == "pinned" and card.pinned)
            if active and sticker_key ~= "sonfive_weakened" then
                pcall(function()
                    if type(sticker.apply) == "function" then sticker:apply(card, false) end
                end)
            end
            card.ability[sticker_key] = nil
        end
    end
    card.ability.perishable = nil
    card.ability.perish_tally = nil
    card.ability.rental = nil
    card.pinned = nil
    card.debuff = nil
    card.ability.debuff = nil
    if SMODS.Stickers and SMODS.Stickers.eternal then
        pcall(function() SMODS.Stickers.eternal:apply(card, true) end)
    end
    card.ability.eternal = true
    card.ability.lovely_starter_lock = true
    lovely_sync_starter_shiny(card)
    if card.set_cost then card:set_cost() end
end

local function open_pack(key, size)
    local center = G.P_CENTERS[key]
    if not center then return end
    center.config = center.config or {}
    center.config.extra = size
    center.config.choose = 1
    G.pack_cards = CardArea(
        G.ROOM.T.x + 9 + G.hand.T.x, G.hand.T.y,
        math.max(1, math.min(size, 5)) * G.CARD_W * 1.1,
        1.05 * G.CARD_H,
        {
            card_limit = size,
            type = "consumeable",
            highlight_limit = 1,
            negative_info = true,
        }
    )
    local game = G.GAME
    local skip_anim = AG ~= nil
    G.E_MANAGER:add_event(Event {
        func = function()
            if G.GAME ~= game then return true end
            if skip_anim then AG.skip_booster_animation = true end
            local booster = SMODS.create_card { key = key, area = G.play }
            booster.states.visible = false
            booster.T.x = G.play.T.x + G.play.T.w / 2 - G.CARD_W * 1.27 / 2
            booster.T.y = G.play.T.y + G.play.T.h / 2 - G.CARD_H * 1.27 / 2
            booster.T.w = G.CARD_W * 1.27
            booster.T.h = G.CARD_H * 1.27
            booster.cost = 0
            booster.from_tag = true
            G.FUNCS.use_card({ config = { ref_table = booster } })
            if skip_anim then
                G.E_MANAGER:add_event(Event {
                    func = function()
                        AG.skip_booster_animation = false
                        return true
                    end,
                })
            end
            return true
        end,
    })
end

local function lovely_defer(func)
    if AG and AG.defer then
        AG.defer(func)
    else
        G.E_MANAGER:add_event(Event {
            func = function()
                func()
                return true
            end,
        })
    end
end

local function offer_starter()
    if G.GAME.lovely_starter_offered then return end
    G.GAME.lovely_starter_offered = true
    local game = G.GAME
    -- Other mods populate banned_keys during reset_game_globals, after a
    -- deck's apply callback. Select only when the new run is initialized.
    lovely_defer(function()
        if G.GAME ~= game then return end
        lovely_defer(function()
            if G.GAME ~= game then return end
            local pool = choose_generation()
            if #pool > 0 then open_pack("p_lovely_starter_mon", #pool) end
        end)
    end)
end

SMODS.Booster {
    key = "starter_mon",
    atlas = "backs",
    pos = { x = 0, y = 0 },
    config = { extra = 3, choose = 1 },
    weight = 0,
    draw_hand = false,
    no_collection = true,
    cost = 0,
    create_card = function(self, card, i)
        local key, direct = starter_for_slot(i or 1)
        if not key then return nil end
        -- Block the real weakened roll during this synchronous creation as
        -- well: removing its badge afterward cannot undo its energy penalty.
        local weakened = SMODS.Stickers and SMODS.Stickers.sonfive_weakened
        local previous_should_apply = weakened and rawget(weakened, "should_apply")
        if weakened then weakened.should_apply = function() return false end end
        local ok, created
        if direct then
            ok, created = pcall(direct_starter_card, key)
        else
            ok, created = pcall(SMODS.create_card, { set = "Joker", key = key, area = G.pack_cards, no_edition = true, skip_materialize = true })
        end
        if weakened then weakened.should_apply = previous_should_apply end
        if not ok then error(created, 0) end
        -- Vanilla create_card can silently ignore a forced banned key.
        -- Verify the actual center, and construct the requested one directly
        -- if a mod replaced it; do not expose a non-starter to the chooser.
        if not (created and created.config and created.config.center == G.P_CENTERS[key]) then
            if created and created.remove then created:remove() end
            created = direct_starter_card(key)
        end
        created.sticker = nil
        created.sticker_run = nil
        lovely_clean_stickers(created)
        local edition = poll_edition("lovely_starter_" .. (i or 1), 1, true)
        local ed_type = lovely_edition_type(edition)
        if edition and ed_type == "poke_shiny" and lovely_edition_type(created.edition) ~= "poke_shiny" then
            -- Sticker cleanup has already locked this card. Allow exactly
            -- this initial roll, then lock the resulting edition again.
            created.ability.lovely_starter_lock = nil
            created:set_edition(edition, true, true)
            created.ability.lovely_starter_lock = true
        end
        lovely_sync_starter_shiny(created)

        created:set_cost()
        -- Only this pack rolls an edition. Reveal after materialization and placement.
        local pack = G.pack_cards
        G.E_MANAGER:add_event(Event {
            blocking = false, blockable = false,
            func = function()
                if not pack or G.pack_cards ~= pack or created.removed or created.added_to_deck then return true end
                if created.area ~= pack or (created.dissolve or 0) > 0 then return false end
                lovely_clean_stickers(created)
                if lovely_edition_type(created.edition) == "poke_shiny" then
                    local shiny = G.P_CENTERS.e_poke_shiny
                    if shiny.on_load then shiny.on_load(created) end
                    lovely_sync_starter_shiny(created)
                    created:juice_up(1, 0.5)
                    play_sound(shiny.sound.sound, shiny.sound.per, shiny.sound.vol)
                end
                return true
            end,
        })
        return created
    end,
    create_UIBox = function(self)
        return make_pack_ui(localize("lovely_starter_pack_title"))
    end,
}

SMODS.Back {
    key = "starter",
    atlas = "backs",
    pos = { x = 0, y = 0 },
    unlocked = true,
    discovered = true,
    config = {},
    apply = function(self)
        apply_effects()
        offer_starter()
    end,
}

if CardSleeves and CardSleeves.Sleeve then
    CardSleeves.Sleeve {
        key = "starter",
        atlas = "sleeves",
        pos = { x = 0, y = 0 },
        unlocked = true,
        discovered = true,
        config = {},
        generate_ui = nil,
        loc_vars = function(self)
            local key = self.key
            if self.get_current_deck_key and self.get_current_deck_key() == "b_lovely_starter" then
                key = "sleeve_lovely_starter_combo"
            end
            return { key = key }
        end,
        apply = function(self)
            apply_effects()
            offer_starter()
            if self.get_current_deck_key and self.get_current_deck_key() == "b_lovely_starter" then
                G.E_MANAGER:add_event(Event {
                    trigger = "after",
                    delay = 0.5,
                    func = function()
                        SMODS.add_card { key = "c_poke_pokeball" }
                        return true
                    end,
                })
            end
        end,
    }
end

-- 御三家卡片版本锁死：已掷出的版本不会再被刷新或替换
if not _G.__lovely_starter_edition_lock then
    _G.__lovely_starter_edition_lock = true
    -- Rebuilds while the starter pack is open may restore the normal artwork.
    local lovely_set_sprites_ref = Card.set_sprites
    function Card:set_sprites(...)
        local ret = lovely_set_sprites_ref(self, ...)
        if G and G.pack_cards and self.area == G.pack_cards and not self.added_to_deck then
            lovely_sync_starter_shiny(self)
        end
        return ret
    end

    local lovely_set_edition_ref = Card.set_edition
    function Card:set_edition(edition, immediate, silent, delay)
        if self.ability and self.ability.lovely_starter_lock and G.pack_cards and self.area == G.pack_cards and not self.added_to_deck then
            local cur = lovely_edition_type(self.edition)
            local want = lovely_edition_type(edition)
            if want ~= cur then return end
        end
        return lovely_set_edition_ref(self, edition, immediate, silent, delay)
    end
end

_G.lovely_offer_starter = offer_starter

if not _G.__lovely_starter_sell_lock then
    _G.__lovely_starter_sell_lock = true

    local can_sell_ref = G.FUNCS.can_sell_card
    if can_sell_ref then
        G.FUNCS.can_sell_card = function(e)
            local card = e and e.config and e.config.ref_table
            if lovely_starter_locked(card) then
                e.config.colour = G.C.UI.BACKGROUND_INACTIVE
                e.config.button = nil
                return
            end
            return can_sell_ref(e)
        end
    end

    local sell_func_ref = G.FUNCS.sell_card
    if sell_func_ref then
        G.FUNCS.sell_card = function(e)
            local card = e and e.config and e.config.ref_table
            if lovely_starter_locked(card) then return end
            return sell_func_ref(e)
        end
    end

    local sell_card_ref = Card.sell_card
    function Card:sell_card()
        if lovely_starter_locked(self) then return end
        return sell_card_ref(self)
    end

    if SMODS.is_eternal then
        local is_eternal_ref = SMODS.is_eternal
        SMODS.is_eternal = function(card, trigger)
            if lovely_starter_locked(card) then return true end
            return is_eternal_ref(card, trigger)
        end
    end

    local add_to_deck_ref = Card.add_to_deck
    function Card:add_to_deck(...)
        local ret = add_to_deck_ref(self, ...)
        if lovely_starter_locked(self) then lovely_clean_stickers(self) end
        return ret
    end

    if pokermon and pokermon.backend_evolve then
        local backend_evolve_ref = pokermon.backend_evolve
        pokermon.backend_evolve = function(card, to_key, energize_amount)
            local locked = lovely_starter_locked(card)
            local virus = card and card.ability
                and (card.ability.maelmc_pokerus or card.ability.pokerus)
            local ret = backend_evolve_ref(card, to_key, energize_amount)
            if locked and card and card.ability then
                if virus then card.ability.maelmc_pokerus = true end
                lovely_clean_stickers(card)
            end
            return ret
        end
    end
end

