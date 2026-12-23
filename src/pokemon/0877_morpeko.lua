local function num_text(n)
    local v = string.format("%.2f", n or 0)
    v = v:gsub("0+$", ""):gsub("%.$", "")
    return v
end

local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local POS = {
    [0] = { x = 0, y = 9 },
    [1] = { x = 2, y = 9 },
}

local FORM_TYPES = {
    [0] = "Lightning",
    [1] = "Dark",
}

local function sync_form_type(card)
    local e = card and card.ability and card.ability.extra
    if not e then return end
    local ptype = FORM_TYPES[e.form or 0] or "Lightning"
    local changed = e.ptype ~= ptype
    e.ptype = ptype
    if changed and card.area and card.area == G.jokers and G.GAME and G.GAME.blind
        and pokermon and pokermon.type_sticker_applied and not pokermon.type_sticker_applied(card) then
        SMODS.recalc_debuff(card)
    end
end

local morpeko = {
    name = "morpeko",
    pokermon_sprite = "morpeko",
    designer = "Licaiwei&Hans",
    config = { extra = {
        form = 0,
        xmult = 1,
        xmult_gain = 0.15,
        payout = 3,
    } },
    rarity = 2,
    cost = 6,
    gen = 8,
    stage = "Basic",
    ptype = "Lightning",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = true,
    attributes = { "xmult", "scaling", "economy", "destroy_card" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        if center and center.ability then sync_form_type(center) end
        return {
            vars = { num_text(e.xmult or 1), e.xmult_gain or 0.15, e.payout or 3 },
            key = ((e.form or 0) == 1) and "j_lovely_morpeko_hangry" or "j_lovely_morpeko",
        }
    end,
    set_ability = function(self, card, initial, delay_sprites)
        card.ability.extra = card.ability.extra or {}
        card.ability.extra.form = card.ability.extra.form or 0
        card.ability.extra.xmult_gain = 0.15
        card.ability.extra.payout = 3
        sync_form_type(card)
        self:set_sprites(card)
    end,
    set_sprites = function(self, card, front)
        if not card.children or not card.children.center or not card.ability then return end
        local e = card.ability.extra or {}
        card.children.center:set_sprite_pos(POS[e.form or 0] or POS[0])
    end,
    add_to_deck = function(self, card, from_debuff)
        self:set_sprites(card)
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if type(e) ~= "table" then return end

        if context.poke_load then
            sync_form_type(card)
            return
        end

        if context.joker_main then
            local hangry = (e.form or 0) == 1
            local played = context.full_hand or {}
            local scored = context.scoring_hand or {}
            e.pending = nil
            e.money_due = nil

            if hangry then
                local bite = {}
                for _, c in ipairs(played) do
                    local found = false
                    for _, s in ipairs(scored) do
                        if s == c then found = true break end
                    end
                    if not found then bite[#bite + 1] = c end
                end
                if #bite > 0 then
                    e.pending = { bite[1] }
                    e.xmult = (e.xmult or 1) + (e.xmult_gain or 0.15)
                end
            else
                if #played == 5 then
                    e.money_due = true
                end
            end

            if (e.xmult or 1) > 1 then
                return { x_mult = e.xmult }
            end
            return nil
        end

        if context.after and not context.blueprint and not e.switch_pending then
            e.switch_pending = true
            if e.pending and #e.pending > 0 then
                SMODS.destroy_cards(e.pending)
                e.pending = nil
            end
            if e.money_due then
                ease_dollars(e.payout or 3)
                e.money_due = nil
            end
            G.E_MANAGER:add_event(Event({
                trigger = 'after',
                delay = 0.35,
                func = function()
                    if card and card.area and card.ability and type(card.ability.extra) == "table" then
                        local current = card.ability.extra
                        local nf = ((current.form or 0) + 1) % 2
                        current.form = nf
                        current.switch_pending = nil
                        sync_form_type(card)
                        self:set_sprites(card)
                        card:juice_up(0.4, 0.4)
                        card_eval_status_text(card, 'extra', nil, nil, nil, {
                            message = (nf == 1) and shout_text("lovely_morpeko_hangry_ex", "饿疯了！")
                                or shout_text("lovely_morpeko_ex", "吃饱了！"),
                            colour = (nf == 1) and G.C.DARK_EDITION or G.C.MONEY,
                        })
                    end
                    if card and card.ability and type(card.ability.extra) == "table" then
                        card.ability.extra.switch_pending = nil
                    end
                    return true
                end,
            }))
        end
    end,
}

return {
    name = "MorpekoCard",
    enabled = true,
    list = { morpeko },
    family = { { key = "morpeko", form = 0 }, { key = "morpeko", form = 1 } },
}
