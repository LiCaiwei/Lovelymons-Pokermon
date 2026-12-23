local LUSAMINE_KEY = "j_lovely_lusamine"
local NIHILEGO_KEY = "j_maelmc_nihilego"

if not (SMODS.Mods.PokermonMaelmc and SMODS.Mods.PokermonMaelmc.can_load ~= false) then
    return { enabled = false }
end

local function fused(card)
    return card and card.config and card.config.center and card.config.center.key == NIHILEGO_KEY
        and card.ability and card.ability.lovely_parasitized
end

local BEASTBALL_KEY = "c_maelmc_beastball"

local function is_ultra_beast(card)
    local center = card and card.config and card.config.center
    return center and (center.stage == "Ultra Beast" or center.rarity == "maelmc_ultra_beast")
end

local function collect_ultra_beasts(extra_card)
    local result = {}
    local seen = {}

    local function add(card)
        if card and not seen[card] and is_ultra_beast(card) then
            seen[card] = true
            result[#result + 1] = card
        end
    end

    if G.jokers and G.jokers.cards then
        for _, card in ipairs(G.jokers.cards) do
            add(card)
        end
    end

    add(extra_card)
    return result
end

if not _G.lovely_lusamine_beastball_rate_hook then
    _G.lovely_lusamine_beastball_rate_hook = true
    local create_card_ref = create_card

    function create_card(...)
        local center = G.P_CENTERS and G.P_CENTERS[BEASTBALL_KEY]
        if center then
            if center.lovely_base_soul_rate == nil then
                center.lovely_base_soul_rate = center.soul_rate or 0
            end
            local count = #SMODS.find_card(LUSAMINE_KEY)
            for _, beast in ipairs(SMODS.find_card(NIHILEGO_KEY)) do
                if fused(beast) then count = count + 1 end
            end
            center.soul_rate = center.lovely_base_soul_rate * (2 ^ count)
        end
        return create_card_ref(...)
    end
end

if not _G.lovely_lusamine_collection_hook then
    _G.lovely_lusamine_collection_hook = true
    local collection_pool_ref = SMODS.collection_pool

    SMODS.collection_pool = function(pool, ...)
        local result = collection_pool_ref(pool, ...)

        if pool == (G.P_CENTER_POOLS and G.P_CENTER_POOLS.Joker) and type(result) == "table" then
            local daycare_index
            local lusamine_index

            for i, center in ipairs(result) do
                if center.key == "j_poke_daycare" then
                    daycare_index = i
                elseif center.key == LUSAMINE_KEY then
                    lusamine_index = i
                end
            end

            if daycare_index and lusamine_index and lusamine_index ~= daycare_index + 1 then
                local lusamine_center = table.remove(result, lusamine_index)
                if lusamine_index < daycare_index then
                    daycare_index = daycare_index - 1
                end
                table.insert(result, daycare_index + 1, lusamine_center)
            end
        end

        return result
    end
end

local lusamine = {
    dependencies = { "PokermonMaelmc" },
    name = "lusamine",
    key = "lusamine",
    rarity = 3,
    cost = 8,
    artist = "Licaiwei",
    designer = "Licaiwei",
    gen = 7,
    stage = "Other",
    atlas = "jokers",
    pos = { x = 9, y = 0 },
    poke_no_custom_atlas = true,
    unlocked = true,
    discovered = true,
    blueprint_compat = false,
    perishable_compat = true,
    eternal_compat = true,
    config = { extra = {} },
    calculate = function(self, card, context)
        if card.debuff or context.blueprint or not context.card_added then return end

        local added = context.card
        if not is_ultra_beast(added) then return end

        local added_extra = added.ability and added.ability.extra
        if type(added_extra) == "table" then
            if added_extra.lovely_lusamine_welcomed then return end
            added_extra.lovely_lusamine_welcomed = true
        end

        for _, beast in ipairs(collect_ultra_beasts(added)) do
            local extra = beast.ability and beast.ability.extra
            if type(extra) == "table" then
                extra.e_limit_up = (extra.e_limit_up or 0) + 1
                if pokermon.energy and pokermon.energy.increase then
                    pokermon.energy.increase(beast, nil, 1, true)
                end
            end
        end
    end,
}

-- Keep the existing Nihilego instance: its energy, hand size and Beast Boost
-- thresholds must survive the fusion without another add_to_deck.
local function install_parasite(host)
    if not host or host.lovely_parasite_installed then return end
    host.lovely_parasite_installed = true
    SMODS.Atlas { key = "nihilego_lusamine", path = "nihilego_lusamine.png", px = 71, py = 95 }
    SMODS.Atlas { key = "nihilego_lusamineShiny", path = "nihilego_lusamine_shiny.png", px = 71, py = 95 }

    local function shiny(card)
        local ed = card.edition
        return ed and (ed.poke_shiny or ed.type == "poke_shiny" or ed.key == "e_poke_shiny")
    end

    local function layer(sprite, atlas, x)
        if sprite.atlas ~= atlas or not sprite.sprite_pos or sprite.sprite_pos.x ~= x or sprite.sprite_pos.y ~= 0 then
            sprite.atlas = atlas
            sprite:set_sprite_pos({x = x, y = 0})
        end
    end

    local function refresh(card)
        local children = card.children
        if not (children and children.center and children.floating_sprite) then return end
        local atlas = G.ASSET_ATLAS[shiny(card) and "lovely_nihilego_lusamineShiny" or "lovely_nihilego_lusamine"]
        if not atlas then return end
        layer(children.center, atlas, 0)
        layer(children.floating_sprite, atlas, 1)
    end

    local function owned(card, key)
        return G.jokers and card.area == G.jokers and not card.removed and not card.getting_sliced
            and not card.destroyed and (card.dissolve or 0) <= 0 and card.config.center.key == key
    end

    local function queue_fusion(card, trainer)
        card.lovely_pair, trainer.lovely_pair = true, true
        local function valid()
            return owned(card, host.key) and owned(trainer, LUSAMINE_KEY) and not fused(card)
        end
        G.E_MANAGER:add_event(Event({func = function()
            if valid() then
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = localize("lovely_parasite_call"), colour = G.C.PURPLE, instant = true
                })
                card:juice_up()
            end
            return true
        end}))
        G.E_MANAGER:add_event(Event({trigger = "after", delay = 0.45, func = function()
            card.lovely_pair, trainer.lovely_pair = nil, nil
            if not valid() then return true end
            local inherit = shiny(trainer) and not shiny(card)
            trainer:remove()
            card.ability.lovely_parasitized = true
            if inherit then card:set_edition("e_poke_shiny", true, true) end
            refresh(card)
            card:juice_up()
            return true
        end}))
    end

    local update = host.update
    function host:update(card, dt)
        if update then update(self, card, dt) end
        if fused(card) then
            refresh(card)
        elseif G.STAGE == G.STAGES.RUN and not G.in_delete_run and not card.lovely_pair
                and owned(card, self.key) then
            for _, trainer in ipairs(G.jokers.cards) do
                if owned(trainer, LUSAMINE_KEY) and not trainer.lovely_pair then
                    queue_fusion(card, trainer)
                    break
                end
            end
        end
    end

    local calculate = host.calculate
    function host:calculate(card, context, ...)
        if fused(card) and context.card_added then
            lusamine.calculate(lusamine, card, context)
        end
        return calculate(self, card, context, ...)
    end

    local loc_vars = host.loc_vars
    function host:loc_vars(queue, card, ...)
        local result = loc_vars(self, queue, card, ...)
        if fused(card) and not card.debuff then
            queue[#queue + 1] = {set = "Other", key = "lovely_parasite"}
        end
        return result
    end
end

install_parasite(SMODS.Centers[NIHILEGO_KEY])

return {
    name = "Lusamine",
    enabled = true,
    list = { lusamine },
    family = { "lusamine" },
}
