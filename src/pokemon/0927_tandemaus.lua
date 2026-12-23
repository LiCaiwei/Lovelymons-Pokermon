local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

-- 土龙节节写法：一家鼠只有一个中心，form 0 = 四口之家、form 1 = 三口之家，
-- 首次出场时 1/6 掷成三口；两个形态共用一个图鉴条目。
local MAUSHOLD_KEYS = {
    [0] = "j_lovely_maushold",
    [1] = "j_lovely_maushold3",
}

-- 坐标以主 Mod 图集里的 maushold 为基准，三口画在紧邻左侧两格
local function maushold_pos(form)
    local info = PokemonSprites and PokemonSprites["maushold"]
    local base = (info and info.base and info.base.pos) or { x = 6, y = 0 }
    if form == 1 then
        return { x = base.x - 2, y = base.y }
    end
    return { x = base.x, y = base.y }
end

local function form_odds(cfg, form)
    if (form or 0) == 1 then return cfg.num, 3 end
    return cfg.num, cfg.dem
end

local function do_maushold_effect(self, card, context)
    if context.before and context.cardarea == G.jokers and not context.blueprint then
        card_eval_status_text(card, 'extra', nil, nil, nil,
            { message = shout_text("lovely_maushold_ex", "鼠数儿！"), colour = G.C.MULT })
    end
    if context.joker_main then
        local message_card = context.blueprint_card or card
        local cfg = self.config.extra
        local e = card.ability.extra or {}
        local mult = e.mult or cfg.mult
        local trials = e.trials or cfg.trials
        local num, dem = form_odds(cfg, e.form)
        for i = 1, trials do
            if SMODS.pseudorandom_probability(card, "lovely_maushold" .. i, num, dem, "lovely_maushold") then
                SMODS.calculate_effect({ mult = mult }, message_card)
            end
        end
    end
end

local tandemaus = {
    name = "tandemaus",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 0, mult_mod = 2, goal = 10 } },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or {}
        local cfg = self.config.extra
        return { vars = {
            e.mult or cfg.mult,
            e.mult_mod or cfg.mult_mod,
            e.goal or cfg.goal,
        } }
    end,
    rarity = 1,
    cost = 4,
    gen = 9,
    stage = "Basic",
    ptype = "Colorless",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local cfg = self.config.extra
        local e = card.ability.extra or {}
        if context.end_of_round and context.game_over == false and context.main_eval and not context.blueprint then
            local target = nil
            local deck = (G.deck and G.deck.cards) or {}
            for _, v in ipairs(deck) do
                if not SMODS.has_no_rank(v) and not v.debuff then
                    if not target or v:get_id() < target:get_id() then
                        target = v
                    end
                end
            end
            if target then
                SMODS.scale_card(card, {
                    ref_value = "mult",
                    scalar_value = "mult_mod",
                    operation = function(ref_table, ref_value, initial, change)
                        ref_table[ref_value] = initial + change
                    end,
                    message_colour = G.C.MULT,
                    no_message = true,
                })
                card_eval_status_text(card, 'extra', nil, nil, nil, {
                    message = shout_text("lovely_tidy_up_ex", "大扫除！"),
                    colour = G.C.MULT,
                })
                pokermon.remove_card(target, card)
            end
        end
        if context.joker_main and (e.mult or 0) > 0 then
            return { mult = e.mult }
        end
        -- 只往一个目标进化，形态由一家鼠自己的 set_ability 掷
        if pokermon.can_evolve(self, card, context, "j_lovely_maushold") and (e.mult or 0) >= (e.goal or cfg.goal) then
            return { message = pokermon.evolve(card, "j_lovely_maushold") }
        end
        if pokermon.can_evolve(self, card, context, "j_lovely_maushold", true) and (e.mult or 0) >= (e.goal or cfg.goal) then
            if not e.juiced then
                e.juiced = true
                juice_card_until(card, function(c)
                    return (c.ability.extra.mult or 0) >= (c.ability.extra.goal or cfg.goal) and c.ability.extra.juiced
                end, true)
            end
        end
    end,
    attributes = { "mult", "scaling", "deck_thinning", "condition_evo" },
}

local maushold = {
    name = "maushold",
    designer = "Licaiwei&Hans",
    config = { extra = { mult = 10, trials = 10, num = 1, dem = 4, form = 0 } },
    loc_vars = function(self, info_queue, center)
        local cfg = self.config.extra
        local e = (center and center.ability and center.ability.extra) or {}
        local num, dem = form_odds(cfg, e.form)
        num, dem = SMODS.get_probability_vars(center, num, dem, "lovely_maushold")
        return { vars = {
            e.mult or cfg.mult,
            e.trials or cfg.trials,
            num,
            dem,
        }, key = MAUSHOLD_KEYS[e.form or 0] }
    end,
    rarity = "poke_safari",
    cost = 8,
    gen = 9,
    stage = "Two",
    ptype = "Colorless",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    set_ability = function(self, card, initial, delay_sprites)
        card.ability.extra = card.ability.extra or {}
        card.ability.extra.form = card.ability.extra.form or 0
        if initial and not card.ability.extra.form_rolled then
            card.ability.extra.form_rolled = true
            if pseudorandom('lovely_maushold_form') < (1/6) then
                card.ability.extra.form = 1
                self:set_sprites(card)
            end
        end
    end,
    set_sprites = function(self, card, front)
        if not card.children or not card.children.center or not card.ability then return end
        local e = card.ability.extra or {}
        card.children.center:set_sprite_pos(maushold_pos(e.form or 0))
    end,
    add_to_deck = function(self, card, from_debuff)
        self:set_sprites(card)
    end,
    calculate = do_maushold_effect,
    attributes = { "mult" },
}

return {
    name = "TandemausFamily",
    enabled = true,
    list = { tandemaus, maushold },
    -- 与土龙节节一样：同一张卡的两个形态挂在一条家族链里，图鉴只有一个条目
    family = { "tandemaus", { key = "maushold", form = 0 }, { key = "maushold", form = 1 } },
}
