local POS = {
    [0] = { x = 8, y = 8 },
    [1] = { x = 10, y = 8 },
}

local EISCUE = "j_lovely_eiscue"

local function refresh(card)
    local center = card and card.config and card.config.center
    if center and center.set_sprites then center:set_sprites(card) end
end

local function restore(card, removed)
    if not card or not card.ability or not card.ability.extra then return end
    local e = card.ability.extra
    if removed then e.shattered = true end
    e.pending_break = nil
    if not e.broken then return end
    e.broken = false
    e.last_hand = nil
    card.ability.perma_debuff = nil
    card:set_debuff(false)
    refresh(card)
    card_eval_status_text(card, "extra", nil, nil, nil, {
        message = localize("lovely_ice_restore_ex"),
        colour = G.C.GREEN,
        instant = true,
    })
end

local raw_calculate_context = SMODS.calculate_context
SMODS.calculate_context = function(context, ...)
    local r1, r2, r3 = raw_calculate_context(context, ...)
    if context and context.remove_playing_cards and context.removed then
        for _, c in ipairs(context.removed) do
            if c and SMODS.has_enhancement(c, "m_glass") then
                for _, j in ipairs(SMODS.find_card(EISCUE, true)) do
                    restore(j, c)
                end
                break
            end
        end
    end
    return r1, r2, r3
end

local eiscue = {
    name = "eiscue",
    designer = "Hans",
    config = { extra = { broken = false } },
    loc_vars = function(self, info_queue, center) return { vars = {} } end,
    rarity = 2,
    cost = 5,
    gen = 8,
    stage = "Basic",
    ptype = "Water",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    set_ability = function(self, card, initial, delay_sprites)
        card.ability.extra = card.ability.extra or {}
        if card.ability.extra.broken == nil then card.ability.extra.broken = false end
    end,
    set_sprites = function(self, card, front)
        if not card.children or not card.children.center or not card.ability then return end
        local e = card.ability.extra or {}
        card.children.center:set_sprite_pos(POS[e.broken and 1 or 0])
    end,
    update = function(self, card, dt)
        if not card.ability or not card.ability.extra then return end
        if G.STAGES and G.STAGE ~= G.STAGES.RUN then return end
        if card.ability.extra.broken and not card.debuff then
            card.debuff = true
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        self:set_sprites(card)
        if not from_debuff and card.ability and card.ability.extra and not card.ability.extra.ice_given then
            card.ability.extra.ice_given = true
            pokermon.create_consumeable("c_poke_icestone")
        end
        if card.ability and card.ability.extra and card.ability.extra.broken then
            card.ability.perma_debuff = true
            card:set_debuff(true)
        end
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.end_of_round and not context.blueprint then
            restore(card)
            e.shattered = nil
            return
        end
        if context.repetition and context.cardarea == G.play then
            if SMODS.has_enhancement(context.other_card, "m_glass") then
                return {
                    message = localize("k_again_ex"),
                    repetitions = 1,
                    card = card,
                }
            end
        end
        if context.after and not context.blueprint and not e.broken and not e.pending_break then
            local has_glass = false
            for _, c in ipairs(context.full_hand or {}) do
                if SMODS.has_enhancement(c, "m_glass") then has_glass = true break end
            end
            if has_glass then
                e.pending_break = true
                local hand = {}
                for _, c in ipairs(context.full_hand or {}) do
                    hand[#hand + 1] = c
                end
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.35,
                    blocking = false,
                    func = function()
                        if card and card.ability and card.ability.extra then
                            local ex = card.ability.extra
                            ex.pending_break = nil
                            if not ex.broken and not ex.shattered then
                                ex.broken = true
                                ex.last_hand = hand
                                card.ability.perma_debuff = true
                                card:set_debuff(true)
                                local center = card.config and card.config.center
                                if center and center.set_sprites then center:set_sprites(card) end
                                card_eval_status_text(card, "extra", nil, nil, nil, {
                                    message = localize("lovely_ice_break_ex"),
                                    colour = G.C.BLUE,
                                    instant = true,
                                })
                            end
                            ex.shattered = nil
                        end
                        return true
                    end,
                }))
            end
        end
    end,
    attributes = { "enhancements", "retrigger" },
}

return {
    name = "Eiscue",
    enabled = true,
    list = { eiscue },
}
