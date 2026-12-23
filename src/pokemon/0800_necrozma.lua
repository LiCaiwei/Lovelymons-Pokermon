local FRAME = { x = 6, y = 4 }

local POS = {
    [0] = { x = 7, y = 4 },
    [1] = { x = 9, y = 4 },
    [2] = { x = 11, y = 4 },
    [3] = { x = 1, y = 5 },
}

local KEYS = {
    [0] = "j_lovely_necrozma",
    [1] = "j_lovely_necrozma_dusk_mane",
    [2] = "j_lovely_necrozma_dawn_wings",
    [3] = "j_lovely_necrozma_ultra",
}

local function form_of(j)
    local e = j and j.ability and j.ability.extra
    if type(e) ~= "table" then return 0 end
    return e.form or 0
end

local function shout_text(key, fallback)
    local s = localize(key)
    if not s or s == "ERROR" or s == key then return fallback end
    return s
end

local function shout(card, text, colour)
    card_eval_status_text(card, 'extra', nil, nil, nil, {
        message = text,
        colour = colour or G.C.MULT,
        instant = true,
    })
end

local function notice(text, colour)
    G.E_MANAGER:add_event(Event({
        trigger = 'after', delay = 0.35, blocking = false,
        func = function()
            attention_text({text = text, major = G.play or G.ROOM or G.ROOM_ATTACH, align = 'cm',
                offset = {x = 0, y = -2.7}, scale = 0.72, colour = colour or G.C.WHITE,
                hold = 2.5 * (G.SETTINGS.GAMESPEED or 1)})
            return true
        end
    }))
end

local function pin(s, p)
    if s and s.set_sprite_pos and s.sprite_pos
        and (s.sprite_pos.x ~= p.x or s.sprite_pos.y ~= p.y) then
        s:set_sprite_pos(p)
    end
end

local function apply_center_frame(card)
    local center_sprite = card.children and card.children.center
    if not center_sprite then return end
    local atlas_key = card.config.center.atlas or "AtlasJokersBasicGen07"
    local atlas = G.ASSET_ATLAS and G.ASSET_ATLAS[atlas_key]
    if not atlas then return end
    if center_sprite.atlas ~= atlas then
        center_sprite.atlas = atlas
        center_sprite:set_sprite_pos(FRAME)
    else
        pin(center_sprite, FRAME)
    end
end

local function apply_sprite(card, form)
    local kids = card and card.children
    if not kids then return end
    apply_center_frame(card)
    pin(kids.floating_sprite, POS[form] or POS[0])
end

local function pin_last(card, delay)
    if not (card and G.jokers) then return end
    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = delay or 0.1,
        func = function()
            if card and card.area == G.jokers
                and G.jokers.cards[#G.jokers.cards] ~= card then
                G.jokers:remove_card(card)
                G.jokers:emplace(card)
                G.jokers:align_cards()
            end
            return true
        end,
    }))
end

local function set_form(self, card, form)
    card.ability.extra.form = form
    apply_sprite(card, form)
    card:juice_up(0.6, 0.6)
    if form == 3 then pin_last(card, 0.2) end
end

local function joker_kind(j)
    if not (j and j.config and j.config.center) then return nil end
    local c = j.config.center
    local nm = tostring(c.name or "")
    local key = tostring(c.key or "")
    if nm:find("solgaleo") or key:find("solgaleo") then return "sol" end
    if nm:find("lunala") or key:find("lunala") then return "lun" end
    return nil
end

local function owns_kind(kind)
    if not (G.jokers and G.jokers.cards) then return false end
    for _, j in ipairs(G.jokers.cards) do
        if joker_kind(j) == kind then return true end
    end
    return false
end

local function owned(key)
    return #SMODS.find_card(key) > 0
end

local function is_shiny(c)
    return c and c.edition and c.edition.poke_shiny or false
end

local function make_shiny(card)
    if not card or is_shiny(card) then return end
    if not (G and G.P_CENTERS and G.P_CENTERS.e_poke_shiny) then return end
    local ed = {}
    if card.edition then
        for k, v in pairs(card.edition) do ed[k] = v end
    end
    ed.poke_shiny = true
    card:set_edition(ed, true, true)
    apply_sprite(card, form_of(card))
    card:juice_up(0.6, 0.6)
end

local HINT_SOL = shout_text("lovely_necro_hint_sol", "{C:red}出售索尔迦雷欧以获得全新力量{}")
local HINT_LUN = shout_text("lovely_necro_hint_lun", "{C:red}出售露奈雅拉以获得全新力量{}")

local function parse_lines(lines)
    local out = {}
    if type(loc_parse_string) ~= "function" then return out end
    for _, l in ipairs(lines) do out[#out + 1] = loc_parse_string(l) end
    return out
end

local function hinted_key(base, tag)
    if not base or not tag or tag == "" then return base end
    local d = G.localization and G.localization.descriptions and G.localization.descriptions.Joker
    if not d then return base end
    local src = d[base]
    if not src then return base end
    local new = base .. "_hint_" .. tag
    if d[new] then return new end
    local lines = {}
    if src.text then
        for _, l in ipairs(src.text) do lines[#lines + 1] = l end
    end
    if tag:find("s", 1, true) then lines[#lines + 1] = HINT_SOL end
    if tag:find("l", 1, true) then lines[#lines + 1] = HINT_LUN end
    local names = type(src.name) == "table" and src.name or { src.name }
    d[new] = {
        name = src.name,
        text = lines,
        text_parsed = parse_lines(lines),
        name_parsed = parse_lines(names),
    }
    return new
end

local nightmare = {
    dependencies = { "Agarmons" },
    name = "necrozma",
    pokermon_sprite = "necrozma",
    designer = "Licaiwei&Hans",
    config = { extra = { form = 0, xgain = 1, xstep = 1, xbonus = 0.5 } },
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        local f = e.form or 0
        local key = KEYS[f]
        if key == "j_lovely_necrozma" then key = nil end
        local base = key or "j_lovely_necrozma"
        local tag = ""
        if f == 0 or f == 2 then
            if owns_kind("sol") then tag = tag .. "s" end
        end
        if f == 0 or f == 1 then
            if owns_kind("lun") then tag = tag .. "l" end
        end
        return { key = hinted_key(base, tag), vars = { string.format("%.1f", e.xgain or 1), e.xstep or 1, e.xbonus or 0.5 } }
    end,
    rarity = 4,
    cost = 20,
    gen = 7,
    stage = "Legendary",
    ptype = "Psychic",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    attributes = { "chips", "mult", "xmult", "editions", "seals" },
    set_ability = function(self, card, initial, delay_sprites)
        card.ability.extra = card.ability.extra or {}
        card.ability.extra.form = card.ability.extra.form or 0
        card.ability.extra.xgain = card.ability.extra.xgain or 1
        card.ability.extra.xstep = card.ability.extra.xstep or 1
        card.ability.extra.xbonus = card.ability.extra.xbonus or 0.5
    end,
    set_sprites = function(self, card, front)
        apply_sprite(card, form_of(card))
    end,
    add_to_deck = function(self, card, from_debuff)
        apply_sprite(card, form_of(card))
    end,
    remove_from_deck = function(self, card)
        if G and G.GAME then G.GAME.lovely_ultra = nil end
    end,
    update = function(self, card, dt)
        if G.STAGE ~= G.STAGES.RUN or not G.jokers then return end
        apply_sprite(card, form_of(card))
        card.ability.extra.volatile = nil
        if form_of(card) == 3 then G.GAME.lovely_ultra = true end
        if form_of(card) == 3 and G.STATE == G.STATES.SELECTING_HAND
            and card.area == G.jokers and G.jokers.cards[#G.jokers.cards] ~= card then
            local dragging = card.states and card.states.drag and card.states.drag.is
            if not dragging then
                G.jokers:remove_card(card)
                G.jokers:emplace(card)
                G.jokers:align_cards()
            end
        end
        for _, j in ipairs(G.jokers.cards) do
            if joker_kind(j) then
                j.sell_cost = 0
            end
        end
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        local form = e.form or 0

        if context.selling_card and not context.blueprint then
            local kind = joker_kind(context.card)
            local shiny = is_shiny(card) or is_shiny(context.card)
            if kind == "sol" then
                if form == 0 then
                    set_form(self, card, 1)
                    if shiny then make_shiny(card) end
                    shout(card, shout_text("lovely_necrozma_dusk_form", "黄昏之鬃！"), G.C.MULT)
                elseif form == 2 then
                    set_form(self, card, 3)
                    if shiny then make_shiny(card) end
                    notice(shout_text("lovely_necrozma_regain", "被夺走的光辉回来了！"), G.C.MULT)
                end
            elseif kind == "lun" then
                if form == 0 then
                    set_form(self, card, 2)
                    if shiny then make_shiny(card) end
                    shout(card, shout_text("lovely_necrozma_dawn_form", "拂晓之翼！"), G.C.MULT)
                elseif form == 1 then
                    set_form(self, card, 3)
                    if shiny then make_shiny(card) end
                    notice(shout_text("lovely_necrozma_regain", "被夺走的光辉回来了！"), G.C.MULT)
                end
            end
            return
        end

        if form == 1 and context.individual and context.cardarea == G.play and not context.blueprint then
            local c = context.other_card
            if c.edition then
                local hearts = c.base and c.base.suit == "Hearts"
                c:set_edition(nil, true)
                e.xgain = (e.xgain or 1) + (e.xstep or 1) + (hearts and (e.xbonus or 0.5) or 0)
            end
        end

        if form == 2 and context.individual and context.cardarea == G.play and not context.blueprint then
            local c = context.other_card
            if c.seal then
                local clubs = c.base and c.base.suit == "Clubs"
                c:set_seal(nil, true)
                e.xgain = (e.xgain or 1) + (e.xstep or 1) + (clubs and (e.xbonus or 0.5) or 0)
            end
        end

        if context.before and not context.blueprint and form ~= 3 then
            local text = context.scoring_name
            local h = text and G.GAME and G.GAME.hands and G.GAME.hands[text]
            if h then
                local chips = tonumber(h.chips) or 0
                local mult = tonumber(h.mult) or 0
                if chips > 0 and mult > 0 and chips ~= mult then
                    e.saved = { text = text, chips = chips, mult = mult }
                    if chips < mult then
                        h.chips = mult
                        update_hand_text({ sound = 'button', volume = 0.7, pitch = 0.8, delay = 0.2 }, { chips = mult, StatusText = true })
                    else
                        h.mult = chips
                        update_hand_text({ sound = 'button', volume = 0.7, pitch = 0.8, delay = 0.2 }, { mult = chips, StatusText = true })
                    end
                    shout(card, shout_text("lovely_necrozma_ex", "光子喷涌！"), G.C.CHIPS)
                end
            end
        end

        if context.after and not context.blueprint then
            if e.saved then
                local h = G.GAME and G.GAME.hands and G.GAME.hands[e.saved.text]
                if h then
                    h.chips = e.saved.chips
                    h.mult = e.saved.mult
                end
                e.saved = nil
            end
            e.equalized = nil
        end

        if context.before and context.cardarea == G.jokers and not context.blueprint
            and (form == 1 or form == 2) then
            local will_gain = (e.xgain or 1) > 1
            if not will_gain then
                for _, c in ipairs(context.scoring_hand or {}) do
                    if (form == 1 and c.edition) or (form == 2 and c.seal) then
                        will_gain = true
                        break
                    end
                end
            end
            if will_gain then
                shout(card, form == 1
                    and shout_text("lovely_dusk_mane_ex", "日光回旋下苍穹！")
                    or shout_text("lovely_dawn_wings_ex", "月华飞溅落灵霄！"), G.C.MULT)
            end
        end

        if context.joker_main and not context.blueprint then
            if form == 3 then
                return
            end
            if (form == 1 or form == 2) and (e.xgain or 1) > 1 then
                return {
                    Xmult = e.xgain,
                }
            end
        end
    end,
}

local MASTER_BALL_APPEND = "masterball"
local BEAST_BALL_SEED = "beastball"
local BOOST_CHANCE = 0.5

local function key_of_kind(kind)
    local want = (kind == "sol") and "solgaleo" or "lunala"
    if not (G.P_CENTERS) then return nil end
    for k, c in pairs(G.P_CENTERS) do
        if c.set == "Joker" and tostring(c.name or ""):find(want) and not tostring(k):find("nebby") then
            return k
        end
    end
    return nil
end

local function necro_form()
    for _, j in ipairs((G and G.jokers and G.jokers.cards) or {}) do
        local key = tostring(j.config and j.config.center and j.config.center.key or "")
        if key:find("necrozma") then
            local e = type(j.ability and j.ability.extra) == "table" and j.ability.extra or {}
            return e.form or 0
        end
    end
    return nil
end

local function blocked(kind)
    local f = necro_form()
    if f == nil then return false end
    if f == 3 then return true end
    if f == 1 and (kind == "necro" or kind == "sol") then return true end
    if f == 2 and (kind == "necro" or kind == "lun") then return true end
    return false
end

local function counterpart_choices()
    local choices = {}
    if not blocked("sol") then
        local key = key_of_kind("sol")
        if key then choices[#choices + 1] = key end
    end
    if not blocked("lun") then
        local key = key_of_kind("lun")
        if key then choices[#choices + 1] = key end
    end
    return choices
end

local function necrozma_boost_target(seed)
    if not G.jokers then return nil end
    local has_necro = necro_form() ~= nil
    local has_sol = owns_kind("sol")
    local has_lun = owns_kind("lun")
    if (has_sol or has_lun) and not has_necro and not blocked("necro")
        and pseudorandom(seed) < BOOST_CHANCE then
        return KEYS[0]
    end
    return nil
end

local function counterpart_boost_target(seed)
    if not G.jokers then return nil end
    local has_necro = necro_form() ~= nil
    local has_sol = owns_kind("sol")
    local has_lun = owns_kind("lun")
    if has_necro and not has_sol and not has_lun then
        local choices = counterpart_choices()
        if #choices > 0 and pseudorandom(seed) < BOOST_CHANCE then
            return pseudorandom_element(choices, pseudoseed(seed .. "_pick"))
        end
    end
    return nil
end

if SMODS and SMODS.add_card and not _G.lovely_necrozma_master_ball_hook then
    _G.lovely_necrozma_master_ball_hook = true
    local orig_add_card = SMODS.add_card
    SMODS.add_card = function(t)
        if type(t) == "table" and t.key_append == MASTER_BALL_APPEND then
            local target = necrozma_boost_target("lovely_necrozma_master_necro")
                or counterpart_boost_target("lovely_necrozma_master_pair")
            if target then
                local args = {}
                for k, v in pairs(t) do args[k] = v end
                args.key = target
                args.attributes = nil
                args.rarity = false
                args.allow_legendaries = true
                return orig_add_card(args)
            end
        end
        return orig_add_card(t)
    end
end

if pokermon and pokermon.create_random_poke_joker and not _G.lovely_necrozma_beast_ball_hook then
    _G.lovely_necrozma_beast_ball_hook = true
    local orig_create_random_poke_joker = pokermon.create_random_poke_joker
    pokermon.create_random_poke_joker = function(pseed, stage, pokerarity, area, poketype)
        if pseed == BEAST_BALL_SEED then
            local boosted = necrozma_boost_target("lovely_necrozma_beast_necro")
            if boosted then
                return SMODS.create_card({ set = "Joker", key = boosted })
            end

            local center = G.P_CENTERS and G.P_CENTERS[KEYS[0]]
            if center and center.stage ~= "Ultra Beast" and not blocked("necro") then
                local original_stage = center.stage
                center.stage = "Ultra Beast"
                local card = orig_create_random_poke_joker(pseed, stage, pokerarity, area, poketype)
                center.stage = original_stage
                return card
            end
        end
        return orig_create_random_poke_joker(pseed, stage, pokerarity, area, poketype)
    end
end

local function gate_center(key, kind)
    if not (G and G.P_CENTERS and key) then return end
    local c = G.P_CENTERS[key]
    if not c or c.lovely_gated then return end
    c.lovely_gated = true
    local orig = c.in_pool
    c.in_pool = function(self, args)
        if blocked(kind) then return false end
        if orig then return orig(self, args) end
        return true
    end
end

local function install_gates()
    if not (G and G.P_CENTERS) then return end
    gate_center("j_lovely_necrozma", "necro")
    gate_center(key_of_kind("sol"), "sol")
    gate_center(key_of_kind("lun"), "lun")
end

install_gates()

if Game and Game.start_run and not Game.lovely_necro_gates then
    Game.lovely_necro_gates = true
    local orig_start_run = Game.start_run
    function Game:start_run(args)
        local r = orig_start_run(self, args)
        install_gates()
        return r
    end
end

local function ultra_cards()
    local out = {}
    for _, j in ipairs((G.jokers and G.jokers.cards) or {}) do
        local raw = j.ability and j.ability.extra
        local e = type(raw) == "table" and raw or {}
        local key = tostring(j.config and j.config.center and j.config.center.key or "")
        if ((e.form or 0) == 3 or key:find("ultra")) and key:find("necrozma") then
            out[#out + 1] = j
        end
    end
    return out
end

if Back and Back.trigger_effect and not Back.lovely_final_balance then
    Back.lovely_final_balance = true
    local orig_trigger = Back.trigger_effect
    Back.trigger_effect = function(self, args)
        local a, b = orig_trigger(self, args)
        if args and args.context == 'final_scoring_step' then
            local cards = ultra_cards()
            local flag = G.GAME and G.GAME.lovely_ultra
            if #cards > 0 or flag then
                local chips = tonumber(a) or tonumber(args.chips) or 0
                local mult = tonumber(b) or tonumber(args.mult) or 0
                if chips ~= mult then
                    local hi = math.max(chips, mult)
                    a, b = hi, hi
                    G.GAME.lovely_pending = {
                        hi = hi,
                        host = cards[1] or (G.jokers and G.jokers.cards and G.jokers.cards[1]),
                    }
                end
            end
        end
        return a, b
    end
end

if update_hand_text and not lovely_balance_text_hook then
    lovely_balance_text_hook = true
    local orig_update_hand_text = update_hand_text
    local function balanced(v, hi)
        return {
            chips = hi,
            mult = hi,
            chip_total = math.floor(hi * hi),
            level = v and v.level,
            handname = v and v.handname,
        }
    end
    update_hand_text = function(delay, val)
        local g = G and G.GAME
        if not g then return orig_update_hand_text(delay, val) end
        local hold = g.lovely_hold
        if hold then
            local picked = G.hand and G.hand.highlighted and #G.hand.highlighted > 0
            local hand = G.GAME and G.GAME.current_round and G.GAME.current_round.hands_played
            if picked or (hand and hold.hand and hand ~= hold.hand) then
                g.lovely_hold = nil
                hold = nil
            end
        end
        local p = g.lovely_pending
        if p and val and val.chips == 0 and val.mult == 0 and val.chip_total ~= nil then
            g.lovely_pending = nil
            g.lovely_hold = {
                hi = p.hi,
                hand = G.GAME.current_round and G.GAME.current_round.hands_played,
            }
            if p.host and p.host.area then
                shout(p.host, shout_text("lovely_ultra_necrozma_ex", "焚天灭世炽光爆！"), G.C.MULT)
            end
            return orig_update_hand_text(delay, balanced(val, p.hi))
        end
        if hold and val and val.chips == 0 and val.mult == 0 then
            return orig_update_hand_text(delay, balanced(val, hold.hi))
        end
        return orig_update_hand_text(delay, val)
    end
end

local function entry(name, sprite, form)
    return {
        name = name,
        dependencies = { "Agarmons" },
        pokermon_sprite = sprite,
        designer = "Licaiwei&Hans",
        config = { extra = { form = form or 0, xgain = 1, xstep = 1, xbonus = 0.5 } },
        loc_vars = function(self, info_queue, card)
            local e = (card and card.ability and card.ability.extra) or self.config.extra
            return { vars = { string.format("%.1f", e.xgain or 1), e.xstep or 1, e.xbonus or 0.5 } }
        end,
        rarity = 4,
        cost = 20,
        gen = 7,
        stage = "Legendary",
        ptype = "Psychic",
        blueprint_compat = false,
        perishable_compat = false,
        eternal_compat = false,
        discovered = true,
        unlocked = true,
        in_pool = function() return false end,
        set_ability = function(self, card, initial, delay_sprites)
            card.ability.extra = card.ability.extra or {}
            if card.ability.extra.form == nil then card.ability.extra.form = form or 0 end
            card.ability.extra.xgain = card.ability.extra.xgain or 1
            card.ability.extra.xstep = card.ability.extra.xstep or 1
            card.ability.extra.xbonus = card.ability.extra.xbonus or 0.5
        end,
        calculate = function(self, card, context)
            return nightmare.calculate(self, card, context)
        end,
    }
end

return {
    name = "NecrozmaCard",
    enabled = true,
    list = {
        nightmare,
        entry("necrozma_dusk_mane", "necrozma_dusk_mane", 1),
        entry("necrozma_dawn_wings", "necrozma_dawn_wings", 2),
        entry("necrozma_ultra", "ultra_necrozma", 3),
    },
    family = {
        "necrozma",
        "necrozma_dusk_mane",
        "necrozma_dawn_wings",
        "necrozma_ultra",
    },
}
