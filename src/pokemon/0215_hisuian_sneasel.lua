if pokermon and pokermon.extended_family then
    local function merge_ext(target_key, entries)
        local list = pokermon.extended_family[target_key] or {}
        for _, m in ipairs(entries) do
            local found = false
            for _, e in ipairs(list) do
                if e.name == m.name then found = true break end
            end
            if not found then list[#list + 1] = m end
        end
        pokermon.extended_family[target_key] = list
    end
    merge_ext("sneasel", {
        { item = true, custom_prefix = "j_lovely_", name = "hisuian_sneasel" },
        { item = true, custom_prefix = "j_lovely_", name = "sneasler" },
    })
    merge_ext("weavile", {
        { item = true, custom_prefix = "j_lovely_", name = "hisuian_sneasel" },
        { item = true, custom_prefix = "j_lovely_", name = "sneasler" },
    })
    merge_ext("hisuian_sneasel", {
        { item = true, custom_prefix = "j_poke_", name = "sneasel" },
        { item = true, custom_prefix = "j_poke_", name = "weavile" },
    })
    merge_ext("sneasler", {
        { item = true, custom_prefix = "j_poke_", name = "sneasel" },
        { item = true, custom_prefix = "j_poke_", name = "weavile" },
    })
end

local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function fmt_num(v)
    local s = string.format("%.2f", (v or 0) + 1e-9)
    return (s:gsub("0+$", ""):gsub("%.$", ""))
end

local SNEASLER_MULT_GAIN = 1.5
local SNEASLER_XMULT_GAIN = 0.1

local function cur_rank()    return localize(G.GAME.current_round.sneaselcard and G.GAME.current_round.sneaselcard.rank or "Ace", 'ranks')
end

local function cur_id()
    return G.GAME.current_round.sneaselcard and G.GAME.current_round.sneaselcard.id or nil
end

local hisuian_sneasel = {
    name = "hisuian_sneasel",
    pokermon_sprite = "hisuian_sneasel",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = 2 } },
    rarity = 2,
    cost = 7,
    gen = 8,
    stage = "Basic",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    item_req = "sunstone",
    attributes = { "rank", "destroy_card", "mult", "item_evo" },
    loc_vars = function(self, info_queue, center)
        if pokermon_config.detailed_tooltips then
            info_queue[#info_queue + 1] = G.P_CENTERS.c_poke_sunstone
        end
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        return { vars = {
            cur_rank(),
            e.mult_mod or self.config.extra.mult_mod,
            e.mult or 0,
        } }
    end,
    calculate = function(self, card, context)
        if context.after and lovely_ensure_sneasel_rank then lovely_ensure_sneasel_rank() end
        local e = card.ability.extra
        local d = self.config.extra
        e.mult = e.mult or d.mult or 0
        e.mult_mod = e.mult_mod or d.mult_mod
        if context.final_scoring_step and #context.full_hand == 1 and not context.blueprint then
            local id = cur_id()
            if id and context.full_hand[1]:get_id() == id then
                context.full_hand[1].to_be_removed_by = card
            end
        end
        if context.destroy_card and context.destroy_card.to_be_removed_by == card and not context.blueprint then
            context.destroy_card.to_be_removed_by = nil
            return { remove = true }
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local hand = context.full_hand or (G.play and G.play.cards) or {}
            local id = cur_id()
            if #hand == 1 and id and hand[1]:get_id() == id then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_hisuian_sneasel_ex", "锐利之爪！"), colour = G.C.MULT })
            end
        end
        if context.joker_main and not context.blueprint then
            local hand = context.full_hand or (G.play and G.play.cards) or {}
            local id = cur_id()
            if #hand == 1 and id and hand[1]:get_id() == id then
                e.mult = e.mult + e.mult_mod
                card:juice_up()
            end
            if (e.mult or 0) > 0 then return { mult = e.mult } end
        end
        return pokermon.item_evo(self, card, context, "j_lovely_sneasler")
    end,
}

local sneasler = {
    name = "sneasler",
    pokermon_sprite = "sneasler",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = SNEASLER_MULT_GAIN, Xmult = 1, Xmult_mod = SNEASLER_XMULT_GAIN } },
    rarity = 3,
    cost = 10,
    gen = 8,
    stage = "One",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "rank", "destroy_card", "mult", "xmult", "scaling" },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        local id = cur_id()
        if id and id < 7 then
            return { key = "j_lovely_sneasler_low", vars = {
                cur_rank(), SNEASLER_XMULT_GAIN,
                fmt_num(e.mult or 0), fmt_num(e.Xmult or 1),
            } }
        elseif id == 7 then
            return { key = "j_lovely_sneasler_mid", vars = {
                cur_rank(), SNEASLER_MULT_GAIN, SNEASLER_XMULT_GAIN,
                fmt_num(e.mult or 0), fmt_num(e.Xmult or 1),
            } }
        end
        return { vars = {
            cur_rank(), SNEASLER_MULT_GAIN,
            fmt_num(e.mult or 0), fmt_num(e.Xmult or 1),
        } }
    end,
    calculate = function(self, card, context)
        if context.after and lovely_ensure_sneasel_rank then lovely_ensure_sneasel_rank() end
        local e = card.ability.extra
        local d = self.config.extra
        e.mult = e.mult or d.mult or 0
        e.Xmult = e.Xmult or d.Xmult or 1
        e.mult_mod = SNEASLER_MULT_GAIN
        e.Xmult_mod = SNEASLER_XMULT_GAIN
        if context.final_scoring_step and #context.full_hand == 1 and not context.blueprint then
            local id = cur_id()
            if id and context.full_hand[1]:get_id() == id then
                context.full_hand[1].to_be_removed_by = card
            end
        end
        if context.destroy_card and context.destroy_card.to_be_removed_by == card and not context.blueprint then
            context.destroy_card.to_be_removed_by = nil
            return { remove = true }
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local hand = context.full_hand or (G.play and G.play.cards) or {}
            local id = cur_id()
            if #hand == 1 and id and hand[1]:get_id() == id then
                card_eval_status_text(card, 'extra', nil, nil, nil,
                    { message = shout_text("lovely_sneasler_ex", "毒手！"), colour = G.C.MULT })
            end
        end
        if context.joker_main and not context.blueprint then
            local hand = context.full_hand or (G.play and G.play.cards) or {}
            local id = cur_id()
            if #hand == 1 and id and hand[1]:get_id() == id then
                if id > 7 then
                    e.mult = e.mult + e.mult_mod
                elseif id < 7 then
                    e.Xmult = e.Xmult + e.Xmult_mod
                else
                    e.mult = e.mult + e.mult_mod
                    e.Xmult = e.Xmult + e.Xmult_mod
                end
                card:juice_up()
            end
            local ret = {}
            local doubled = (#G.consumeables.cards == 0)
            local m = e.mult or 0
            local xm = e.Xmult or 1
            if m > 0 then ret.mult = doubled and m * 2 or m end
            if xm ~= 1 then ret.Xmult = doubled and xm * 2 or xm end
            if next(ret) then return ret end
        end
    end,
}

local function sneasel_family_present()
    for _, j in ipairs((G and G.jokers and G.jokers.cards) or {}) do
        local k = tostring((j.config and j.config.center and j.config.center.key) or "")
        if k:find("sneasel") or k:find("sneasler") or k:find("weavile") then return true end
    end
    return false
end

local function living_bases(exclude)
    local list = {}
    for _, c in ipairs((G and G.playing_cards) or {}) do
        if c ~= exclude and c.base and not SMODS.has_no_rank(c) then
            list[#list + 1] = c.base
        end
    end
    return list
end

local function rank_still_alive(rank, exclude)
    for _, c in ipairs((G and G.playing_cards) or {}) do
        if c ~= exclude and c.base and c.base.id == rank then return true end
    end
    return false
end

if create_card and not lovely_sneasel_rank_hook then
    lovely_sneasel_rank_hook = true
    local orig_create_card = create_card
    create_card = function(_type, _area, legendary, _rarity, skip_materialize, soulable, forced_key, key_append)
        local c = orig_create_card(_type, _area, legendary, _rarity, skip_materialize, soulable, forced_key, key_append)
        if c and c.playing_card and c.base and G and G.GAME and not G.GAME.lovely_sneasel_fixing
            and sneasel_family_present() and not rank_still_alive(c.base.id, c) then
            local pool = living_bases(c)
            if #pool > 0 then
                G.GAME.lovely_sneasel_fixing = true
                local base = pool[math.floor(pseudorandom(pseudoseed("lovely_sneasel_rank")) * #pool) + 1]
                if base then
                    local suit = c.base.suit
                    local pick = nil
                    for _, b in ipairs(pool) do
                        if b.suit == suit and b.id == base.id then pick = b break end
                    end
                    c:set_base(pick or base)
                end
                G.GAME.lovely_sneasel_fixing = nil
            end
        end
        return c
    end
end

local function living_rank_card(exclude)
    local pool = {}
    for _, c in ipairs((G and G.playing_cards) or {}) do
        if c ~= exclude and c.base and not SMODS.has_no_rank(c) then
            pool[#pool + 1] = c
        end
    end
    if #pool == 0 then return nil end
    return pool[math.floor(pseudorandom(pseudoseed("lovely_sneasel_reroll")) * #pool) + 1]
end

local function ensure_sneasel_rank()
    if not (G and G.GAME and G.GAME.current_round) then return end
    local cur = G.GAME.current_round.sneaselcard
    if not cur or not cur.id then return end
    if rank_still_alive(cur.id, nil) then return end
    local c = living_rank_card(nil)
    if not c then return end
    cur.rank = c.base.value
    cur.id = c.base.id
end

lovely_ensure_sneasel_rank = ensure_sneasel_rank

if pokermon and pokermon.reset_rank and not lovely_sneasel_reset_hook then
    lovely_sneasel_reset_hook = true
    local orig_reset_rank = pokermon.reset_rank
    pokermon.reset_rank = function(name)
        orig_reset_rank(name)
        if name == "sneaselcard" then ensure_sneasel_rank() end
    end
end

return {
    name = "SneaslerFamily",
    enabled = true,
    list = { hisuian_sneasel, sneasler },
    family = {},
}
