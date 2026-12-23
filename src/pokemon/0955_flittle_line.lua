local SPEED_TAG = "tag_skip"
local COLORLESS_ENERGY = "c_poke_colorless_energy"

local function add_speed_tag(card)
    G.E_MANAGER:add_event(Event({
        func = function()
            add_tag(Tag(SPEED_TAG))
            play_sound("generic1", 0.9 + math.random() * 0.1, 0.8)
            play_sound("holo1", 1.2 + math.random() * 0.1, 0.4)
            return true
        end,
    }))
    card:juice_up(0.35, 0.4)
end

local function add_negative_energy()
    if not (G.consumeables and G.consumeables.config) then return end
    local created = SMODS.create_card({
        set = "poke_energy",
        key = COLORLESS_ENERGY,
        area = G.consumeables,
        skip_materialize = true,
    })
    if not created then return end
    G.consumeables:emplace(created)
    created:set_edition({ negative = true }, true, true)
    created:juice_up(0.5, 0.5)
end

local function queue_energy(count)
    if count <= 0 then return end
    G.E_MANAGER:add_event(Event({
        trigger = "after",
        delay = 0.35,
        func = function()
            for _ = 1, count do
                add_negative_energy()
            end
            return true
        end,
    }))
end

local function tag_info()
    return {
        key = SPEED_TAG,
        set = "Tag",
        specific_vars = { 5, 5 * (G.GAME.skips or 0) },
    }
end

local flittle = {
    name = "flittle",
    designer = "Hans",
    config = { extra = { skips = 0 }, evo_rqmt = 3 },
    poke_custom_values_to_keep = { "skips" },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = tag_info()
        end
        return { vars = { card.ability.extra.skips or 0, self.config.evo_rqmt } }
    end,
    rarity = 3,
    cost = 4,
    gen = 9,
    stage = "Basic",
    ptype = "Psychic",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.skip_blind and not context.blueprint then
            e.skips = (e.skips or 0) + 1
            add_speed_tag(card)

            if e.skips >= self.config.evo_rqmt
                and pokermon.can_evolve(self, card, context, "j_lovely_espathra", true) then
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.45,
                    func = function()
                        if card and not card.gone then
                            pokermon.evolve(card, "j_lovely_espathra")
                        end
                        return true
                    end,
                }))
            end
        end
    end,
    attributes = { "generation", "scaling_evo" },
}

local espathra = {
    name = "espathra",
    designer = "Hans",
    config = { extra = { skips = 0 } },
    poke_custom_values_to_keep = { "skips" },
    loc_vars = function(self, info_queue, card)
        if info_queue then
            info_queue[#info_queue + 1] = tag_info()
            if G.P_CENTERS[COLORLESS_ENERGY] then
                info_queue[#info_queue + 1] = G.P_CENTERS[COLORLESS_ENERGY]
            end
        end
        return { vars = { card.ability.extra.skips or 0 } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 9,
    stage = "One",
    ptype = "Psychic",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra

        if context.skip_blind and not context.blueprint then
            e.skips = (e.skips or 0) + 1
            add_speed_tag(card)
        end

        if context.selling_self and not context.blueprint then
            queue_energy(e.skips or 0)
        end
    end,
    attributes = { "generation" },
}

return {
    name = "Flittle Line",
    enabled = true,
    list = { flittle, espathra },
}
