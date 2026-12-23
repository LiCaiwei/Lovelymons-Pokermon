local this_mod = SMODS.current_mod
local PIKACHU_KEY = "j_poke_pikachu"
local GMAX_KEY = "j_poke_gmax_pikachu"
local COSTUME_COUNT = 6
local HAT_ATLAS_KEY = "agar_pikachu_hats"
local HAT_COUNT = 8

local function config()
    return _G.lovely_config or {}
end

local function enabled()
    return config().costume_pikachu ~= false
end

local function costume_enabled()
    return enabled() and config().pikachu_costume ~= false
end

local function hat_enabled()
    return enabled() and config().pikachu_hats ~= false
end

local function find_atlas(shiny)
    if not G.ASSET_ATLAS then return nil end
    local suffix = shiny and "pikachu_costumes_shiny" or "pikachu_costumes"
    local direct = G.ASSET_ATLAS["lovely_" .. suffix] or G.ASSET_ATLAS[suffix]
    if direct then return direct end
    for key, atlas in pairs(G.ASSET_ATLAS) do
        if type(key) == "string" and key:sub(-#suffix) == suffix then
            return atlas
        end
    end
    return nil
end

local function costume_atlas(shiny)
    local atlas = find_atlas(shiny)
    if not atlas then return nil, 0 end
    local cols = atlas.columns or (atlas.image and atlas.image:getWidth() / atlas.px) or 0
    return atlas, math.min(COSTUME_COUNT, math.floor(cols))
end

local function hat_available()
    return G.ASSET_ATLAS and G.ASSET_ATLAS[HAT_ATLAS_KEY] ~= nil
end

local function force_hat_config()
    if hat_enabled() and _G.agarmons_config then
        _G.agarmons_config.pikachus_with_hats = true
    elseif _G.agarmons_config then
        _G.agarmons_config.pikachus_with_hats = false
    end
end

local function release_hat_config()
    if _G.agarmons_config then
        _G.agarmons_config.pikachus_with_hats = false
    end
end

-- Slot zero is an explicit plain Pikachu. Agarmons treats nil as a new hat roll.
local function random_style(extra)
    local _, costumes = costume_atlas()
    if not costume_enabled() then costumes = 0 end
    local hats = hat_enabled() and hat_available() and HAT_COUNT or 0
    local total = 1 + costumes + hats
    local roll = 0
    if total > 1 then
        if G.STAGE == G.STAGES.RUN then
            roll = math.floor(pseudorandom(pseudoseed("lovemon_pikachu_style")) * total)
        else
            -- Collection previews must not advance the run's style sequence.
            roll = love.math.random(0, total - 1)
        end
    end
    extra.lovemon_pika_costume = roll > 0 and roll <= costumes and roll or nil
    extra.wearing_hat = roll > costumes and (roll - costumes - 1) or -1
    extra.lovemon_pika_hat = extra.wearing_hat
end

local function ensure_style(card)
    local e = card.ability and card.ability.extra
    if type(e) ~= "table" then return end
    if e.lovemon_pika_hat == nil then
        if e.lovemon_pika_costume then
            e.lovemon_pika_hat = -1
        elseif e.wearing_hat ~= nil then
            e.lovemon_pika_hat = e.wearing_hat
        else
            random_style(e)
        end
        force_hat_config()
    end
    e.wearing_hat = hat_enabled() and e.lovemon_pika_hat or -1
end

local function is_shiny(card, center)
    local atlas_name = type(center and center.atlas) == "string" and center.atlas or ""
    if atlas_name:find("Shiny", 1, true) or atlas_name:find("shiny", 1, true) then
        return true
    end
    local edition = card.edition
    if type(edition) == "table" then
        if edition.key == "e_poke_shiny" or edition.e_poke_shiny or edition.poke_shiny then
            return true
        end
    end
    return false
end

local function apply_costume(card, center)
    if not card or not card.children or not card.children.center then return end
    center = center or card.config and card.config.center
    if not center or center.key ~= PIKACHU_KEY then return end
    local extra = card.ability and card.ability.extra
    local index = costume_enabled() and type(extra) == "table" and tonumber(extra.lovemon_pika_costume)
    if not index then return end
    local atlas, costumes = costume_atlas(is_shiny(card, center))
    if not atlas or index < 1 or index > costumes then return end
    local sprite = card.children.center
    if sprite.atlas == atlas and sprite.sprite_pos and sprite.sprite_pos.x == index - 1
        and sprite.sprite_pos.y == 0 then return end
    sprite.atlas = atlas
    sprite:set_sprite_pos({ x = index - 1, y = 0 })
end

local old_set_sprites = Card.set_sprites
function Card:set_sprites(center, ...)
    local result = old_set_sprites(self, center, ...)
    local ok, err = pcall(apply_costume, self, center)
    if not ok then print("[LovelyPokermon] pikachu costume sprite: " .. tostring(err)) end
    return result
end

local old_set_ability = Card.set_ability
function Card:set_ability(center, ...)
    if center == nil then return self end
    -- Temporary Gigantamax replaces ability.extra. Save the look, not the ability.
    local prev = self.config and self.config.center
    local old = self.ability and self.ability.extra
    local look
    if center and prev and type(old) == "table" then
        if prev.key == PIKACHU_KEY and center.key == GMAX_KEY then
            look = { costume = old.lovemon_pika_costume, hat = old.lovemon_pika_hat or old.wearing_hat }
        elseif prev.key == GMAX_KEY and center.key == PIKACHU_KEY then
            look = old.lovemon_pika_return
        end
    end
    local result = old_set_ability(self, center, ...)
    local extra = self.ability and self.ability.extra
    if look and type(extra) == "table" then
        if center.key == GMAX_KEY then
            extra.lovemon_pika_return = look
        else
            extra.lovemon_pika_costume, extra.lovemon_pika_hat = look.costume, look.hat
        end
    end
    center = center or self.config and self.config.center
    if center and center.key == PIKACHU_KEY and type(self.ability) == "table" and type(self.ability.extra) == "table" then
        ensure_style(self)
        local ok, err = pcall(apply_costume, self, center)
        if not ok then print("[LovelyPokermon] pikachu costume apply: " .. tostring(err)) end
    end
    return result
end

-- Reapply after an atlas refresh or save load, before the center (-10) and hats (21).
SMODS.DrawStep {
    key = "lovemon_pikachu_style",
    order = -21,
    conditions = { facing = "front" },
    func = function(card)
        local center = card.config and card.config.center
        if not center or center.key ~= PIKACHU_KEY then return end
        ensure_style(card)
        if center.discovered or card.bypass_discovery_center then apply_costume(card, center) end
    end,
}

local function refresh_area(area)
    if not area or type(area.cards) ~= "table" then return end
    for _, card in ipairs(area.cards) do
        if card.config and card.config.center and card.config.center.key == PIKACHU_KEY then
            local shiny = card.edition and (card.edition.key == "e_poke_shiny" or card.edition.e_poke_shiny)
            local shiny_center = G.P_CENTERS and G.P_CENTERS.e_poke_shiny
            if shiny and shiny_center and shiny_center.on_load then
                shiny_center.on_load(card)
            else
                card:set_sprites(card.config.center)
            end
        end
    end
end

function G.FUNCS.lovemon_pikachu_costume_toggle(enabled_value)
    local cfg = config()
    cfg.costume_pikachu = enabled_value == true
    if enabled_value == true then
        force_hat_config()
    else
        release_hat_config()
    end
    pcall(function()
        SMODS.save_mod_config(this_mod)
    end)
    refresh_area(G.jokers)
    refresh_area(G.shop_jokers)
    refresh_area(G.pack_cards)
end

function G.FUNCS.lovemon_pikachu_costume_style_toggle(enabled_value)
    config().pikachu_costume = enabled_value == true
    pcall(function()
        SMODS.save_mod_config(this_mod)
    end)
    refresh_area(G.jokers)
    refresh_area(G.shop_jokers)
    refresh_area(G.pack_cards)
end

function G.FUNCS.lovemon_pikachu_hat_toggle(enabled_value)
    config().pikachu_hats = enabled_value == true
    force_hat_config()
    pcall(function()
        SMODS.save_mod_config(this_mod)
    end)
    refresh_area(G.jokers)
    refresh_area(G.shop_jokers)
    refresh_area(G.pack_cards)
end
