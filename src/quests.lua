local function quests()
    if not G.GAME then return {} end
    G.GAME.lovely_quests = G.GAME.lovely_quests or {}
    return G.GAME.lovely_quests
end

local function suit_counts()
    if not (G.GAME and G.playing_cards) then return 0, 0 end
    local red, black = 0, 0
    for _, c in ipairs(G.playing_cards) do
        local suit = c.base and c.base.suit
        if suit == "Hearts" or suit == "Diamonds" then
            red = red + 1
        elseif suit == "Spades" or suit == "Clubs" then
            black = black + 1
        end
    end
    return red, black
end

local function color_leads(st)
    st = st or quests()
    local red, black = suit_counts()
    if G.GAME and st == G.GAME.lovely_quests then
        if st.color_base_red == nil or st.color_base_black == nil then
            st.color_base_red = red
            st.color_base_black = black
        end
    end
    local base_red = st.color_base_red or red
    local base_black = st.color_base_black or black
    local imbalance = (red - black) - (base_red - base_black)
    if imbalance >= 0 then return imbalance, 0, red, black end
    return 0, -imbalance, red, black
end

local function migrate_color_notices(st, red_lead, black_lead)
    if st.color_fix_version == 2 then return end
    st.color_fix_version = 2
    if red_lead < 10 then st.land_notice_10 = nil end
    if red_lead < 20 then st.land_notice_20 = nil end
    if black_lead < 10 then st.sea_notice_10 = nil end
    if black_lead < 20 then st.sea_notice_20 = nil end
end

local NOTICE_SCALE, NOTICE_HOLD = 0.56, 3.8
-- Restart clears pending release events. Keep positions local to each run.
local slots_by_run = setmetatable({}, {__mode = "k"})

local adapt_notice, adapt_book
local function install_notice_stack()
    if _G.__lovely_notice_stack_hook or type(attention_text) ~= "function" then return end
    _G.__lovely_notice_stack_hook = true
    local previous_attention_text = attention_text
    attention_text = function(args, ...)
        if type(args) == "table" and args.align == "cm" and type(args.offset) == "table"
            and args.offset.y == -2.7 and G.E_MANAGER then
            adapt_notice(args)
            local run = G.GAME or G
            local notice_slots = slots_by_run[run]
            if not notice_slots then
                notice_slots = {}
                slots_by_run[run] = notice_slots
            end
            local slot = 1
            while notice_slots[slot] do slot = slot + 1 end
            notice_slots[slot] = true
            local gap = 0.95 * (args.scale or NOTICE_SCALE)
            args.offset = { x = args.offset.x or 0, y = -2.7 + (slot - 1) * gap }
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = (tonumber(args.hold) or NOTICE_HOLD) + 0.5,
                blocking = false,
                blockable = false,
                func = function()
                    notice_slots[slot] = nil
                    return true
                end,
            }))
        end
        return previous_attention_text(args, ...)
    end
end

local function announce(text, colour)
    install_notice_stack()
    if not (G.E_MANAGER and attention_text) then return end
    local run = G.GAME
    G.E_MANAGER:add_event(Event({
        trigger = "after",
        delay = 0.12,
        blocking = false,
        blockable = false,
        func = function()
            if G.GAME ~= run then return true end
            attention_text({
                scale = NOTICE_SCALE,
                text = text,
                hold = NOTICE_HOLD * (G.SETTINGS.GAMESPEED or 1),
                align = "cm",
                offset = { x = 0, y = -2.7 },
                major = G.play or G.ROOM or G.ROOM_ATTACH,
                colour = colour or G.C.WHITE,
            })
            return true
        end,
    }))
end

-- Quest rewards may overfill the team. Check live slots only at blind selection.
local select_blind_ref = G.FUNCS.select_blind
local last_capacity_notice
G.FUNCS.select_blind = function(e, ...)
    local area = G.jokers
    if G.blind_select and area and #area.cards > area.config.card_limit then
        -- UIElement:click locks one_press buttons before calling us.
        if e then e.disable_button = false end
        local now = G.TIMERS.REAL
        if not last_capacity_notice or now - last_capacity_notice >= 1 then
            last_capacity_notice = now
            announce(localize("lovely_team_over_capacity"), G.C.WHITE)
        end
        return
    end
    return select_blind_ref(e, ...)
end

local function queue_notice(text, options)
    if not text then return end
    options = options or {}
    announce(text, options.colour or G.C.WHITE)
    if options.sound and G.E_MANAGER then
        local run = G.GAME
        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = options.sound_delay or 0,
            blocking = false,
            blockable = false,
            func = function()
                if G.GAME ~= run then return true end
                local cfg = rawget(_G, "lovely_config") or {}
                if cfg.quest_cries ~= false then play_sound(options.sound, 1, 1) end
                return true
            end,
        }))
    end
end

adapt_notice, adapt_book = assert(SMODS.load_file("src/quest_dialogue.lua"))()(queue_notice)

local quest_cries = {
    bl_lovely_distorted_world = "lovely_cry_giratina",
    bl_lovely_tree_of_life = "lovely_cry_xerneas",
    bl_lovely_cocoon_of_destruction = "lovely_cry_yveltal",
    bl_lovely_end_land = "lovely_cry_groudon",
    bl_lovely_primal_sea = "lovely_cry_kyogre",
}

local quest_rewards = {
    bl_lovely_distorted_world = { "j_lovely_giratina", "j_poke_giratina" },
    bl_lovely_tree_of_life = { "j_agar_xerneas", "j_poke_xerneas" },
    bl_lovely_cocoon_of_destruction = { "j_agar_yveltal", "j_poke_yveltal" },
    bl_lovely_end_land = { "j_agar_groudon", "j_poke_groudon" },
    bl_lovely_primal_sea = { "j_agar_kyogre", "j_poke_kyogre" },
}

local function quest_cry_enabled()
    local cfg = rawget(_G, "lovely_config") or {}
    return cfg.quest_cries ~= false
end

local function owns_quest_reward(key)
    for _, reward_key in ipairs(quest_rewards[key] or {}) do
        if SMODS.find_card then
            local found = SMODS.find_card(reward_key)
            if type(found) == "table" and found[1] then return true end
        end
    end
    return false
end

local victory_lines = {
    bl_lovely_distorted_world="lovely_quest_giratina_defeat",
    bl_lovely_tree_of_life="lovely_quest_life_defeat",
    bl_lovely_cocoon_of_destruction="lovely_quest_destruction_defeat",
    bl_lovely_end_land="lovely_quest_land_defeat",
    bl_lovely_primal_sea="lovely_quest_sea_defeat",
}
local function give_quest_reward(key)
    local run = G.GAME
    local candidates = quest_rewards[key]
    if not candidates then return end
    local reward_key
    for _, candidate in ipairs(candidates) do
        if G.P_CENTERS[candidate] then
            reward_key = candidate
            break
        end
    end
    if not reward_key then return end
    G.E_MANAGER:add_event(Event({
        func = function()
            if G.GAME ~= run then return true end
            play_sound('timpani')
            local card = SMODS.add_card({ set = 'Joker', key = reward_key })
            if card and card.area == G.jokers then
                queue_notice(localize(victory_lines[key]))
            end
            return true
        end,
    }))
end

local function set_next_boss(key, text, options)
    options = options or {}
    if not (G.GAME and G.GAME.round_resets and G.GAME.round_resets.blind_choices) then return end
    if not options.silent then
        if quest_cries[key] and quest_cry_enabled() then play_sound(quest_cries[key], 1, 1) end
        queue_notice(text or localize('lovely_quest_boss_shift'))
    end
    local ante = G.GAME.round_resets.ante
    local force_next_ante = G.GAME.blind and G.GAME.blind.boss
    G.E_MANAGER:add_event(Event({
        trigger = "condition",
        blocking = false,
        func = function()
            if not G.blind_select then return false end
            if force_next_ante and G.GAME.round_resets.ante < ante + 1 then return false end
            local par = G.blind_select_opts and G.blind_select_opts.boss and G.blind_select_opts.boss.parent
            if not par then return false end
            G.GAME.round_resets.blind_choices.Boss = key
            G.blind_select_opts.boss = UIBox{
                T = { par.T.x, 0, 0, 0 },
                definition = {
                    n = G.UIT.ROOT,
                    config = { align = "cm", colour = G.C.CLEAR },
                    nodes = {
                        UIBox_dyn_container(
                            { create_UIBox_blind_choice('Boss') },
                            false,
                            get_blind_main_colour('Boss'),
                            mix_colours(G.C.BLACK, get_blind_main_colour('Boss'), 0.8)
                        ),
                    },
                },
                config = {
                    align = "bmi",
                    offset = { x = 0, y = G.ROOM.T.y + 9 },
                    major = par,
                    xy_bond = 'Weak',
                },
            }
            par.config.object = G.blind_select_opts.boss
            par.config.object:recalculate()
            G.blind_select_opts.boss.parent = par
            G.blind_select_opts.boss.alignment.offset.y = 0
            return true
        end,
    }))
end

local function negative(card)
    return card and card.edition and card.edition.negative
end

local function scored_cards(context)
    local list, seen = {}, {}
    for _, card in ipairs(context.scoring_hand or {}) do
        if not seen[card] and not card.debuff and card.area == G.play
            and not card.gone and not card.destroyed and not card.shattered and not card.getting_sliced then
            seen[card] = true
            list[#list+1] = card
        end
    end
    return list
end

SMODS.Blind({
    key = "distorted_world",
    dependencies = { "PokermonMaelmc" },
    name = "反转世界",
    loc_txt = {
        name = "反转世界",
        text = {
            "每次出牌消耗次数后",
            "交换剩余出牌次数与弃牌次数",
        },
    },
    dollars = 5,
    mult = 3,
    boss = { showdown = false, min = 1, max = 100 },
    artist = "Licaiwei",
    boss_colour = HEX("15121D"),
    atlas = "lovely_legends",
    prefix_config = { atlas = false },
    pos = { x = 0, y = 0 },
    in_pool = function() return false end,
    set_blind = function(self)
        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.5,
            blocking = false,
            blockable = false,
            func = function()
                queue_notice(localize("lovely_quest_giratina_enter"), {
                    colour = HEX("C9A227"),
                })
                return true
            end,
        }))
    end,
    defeat = function(self)
        quests().giratina_clear = true
        give_quest_reward("bl_lovely_distorted_world")
    end,
    press_play = function(self)
        local blind = G.GAME.blind
        -- The base game has already queued the cost of this hand.
        G.E_MANAGER:add_event(Event({trigger = "immediate", func = function()
            if blind.disabled or G.GAME.blind ~= blind then return true end
            local round = G.GAME.current_round
            local delta = round.discards_left - round.hands_left
            if delta ~= 0 then
                ease_hands_played(delta, true)
                ease_discard(-delta, true)
                blind:wiggle()
            end
            return true
        end}))
    end,
})

SMODS.Blind({
    key = "tree_of_life",
    dependencies = { "PokermonMaelmc", "Agarmons" },
    name = "生命之树",
    loc_txt = {
        name = "生命之树",
        text = {
            "出牌后复制所有计分牌置于手中",
            "每复制一张，盲注要求增加初始值的10%",
        },
    },
    dollars = 5,
    mult = 3,
    boss = { showdown = false, min = 1, max = 100 },
    artist = "Licaiwei",
    boss_colour = HEX("2F78B7"),
    atlas = "lovely_legends",
    prefix_config = { atlas = false },
    pos = { x = 0, y = 3 },
    in_pool = function() return false end,
    set_blind = function(self)
        G.GAME.lovely_tree_base_chips = G.GAME.blind.chips
        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.5,
            blocking = false,
            blockable = false,
            func = function()
                queue_notice(localize("lovely_quest_life_enter"), {
                    colour = HEX("2F78B7"),
                })
                return true
            end,
        }))
    end,
    defeat = function(self)
        quests().life_clear = true
        give_quest_reward("bl_lovely_tree_of_life")
    end,
    calculate = function(self, blind, context)
        if blind.disabled or not context.after or context.blueprint or context.retrigger_joker then return end
        local cards = scored_cards(context)
        if #cards == 0 then return end
        local copies = {}
        local base = G.GAME.lovely_tree_base_chips or blind.chips
        G.GAME.lovely_tree_base_chips = base
        for _, card in ipairs(cards) do
            G.playing_card = (G.playing_card or 0) + 1
            local copy = copy_card(card, nil, nil, G.playing_card)
            copy:add_to_deck()
            G.deck.config.card_limit = G.deck.config.card_limit + 1
            table.insert(G.playing_cards, copy)
            G.hand:emplace(copy)
            copy:start_materialize()
            copies[#copies+1] = copy
        end
        blind.chips = blind.chips + base * #copies / 10
        blind.chip_text = number_format(blind.chips)
        if G.HUD_blind then G.HUD_blind:recalculate() end
        blind:wiggle()
        playing_card_joker_effects(copies)
    end,
})

SMODS.Blind({
    key = "cocoon_of_destruction",
    dependencies = { "PokermonMaelmc", "Agarmons" },
    name = "破坏之茧",
    loc_txt = {
        name = "破坏之茧",
        text = {
            "出牌后摧毁所有计分牌",
            "每摧毁一张，扣除相当于",
            "初始盲注要求5%的已获分数",
        },
    },
    dollars = 5,
    mult = 3,
    boss = { showdown = false, min = 1, max = 100 },
    artist = "Licaiwei",
    boss_colour = HEX("7A1722"),
    atlas = "lovely_legends",
    prefix_config = { atlas = false },
    pos = { x = 0, y = 4 },
    in_pool = function() return false end,
    set_blind = function(self)
        G.GAME.lovely_cocoon_base_chips = G.GAME.blind.chips
        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.5,
            blocking = false,
            blockable = false,
            func = function()
                queue_notice(localize("lovely_quest_destruction_enter"), {
                    colour = HEX("7A1722"),
                })
                return true
            end,
        }))
    end,
    defeat = function(self)
        G.GAME.lovely_cocoon_base_chips = nil
        quests().destruction_clear = true
        for _, card in ipairs((G.jokers and G.jokers.cards) or {}) do
            if card.lovely_cocoon_debuffed then
                card.lovely_cocoon_debuffed = nil
                card:set_debuff(false)
            end
        end
        give_quest_reward("bl_lovely_cocoon_of_destruction")
    end,
    calculate = function(self, blind, context)
        if blind.disabled or not context.after or context.blueprint or context.retrigger_joker then return end
        local cards = scored_cards(context)
        if #cards == 0 then return end
        local base = G.GAME.lovely_cocoon_base_chips or blind.chips
        G.GAME.lovely_cocoon_base_chips = base
        SMODS.destroy_cards(cards, {immediate = false})
        local count = 0
        for _, card in ipairs(cards) do
            if card.destroyed or card.shattered or card.getting_sliced then count = count + 1 end
        end
        if count == 0 then return end
        -- The game queues the hand score before context.after. Deduct after it lands.
        G.E_MANAGER:add_event(Event({
            trigger = "immediate",
            func = function()
                local remaining = G.GAME.chips - base * count / 20
                G.GAME.chips = remaining > 0 and remaining or 0
                blind:wiggle()
                return true
            end,
        }))
    end,
})

SMODS.Blind({
    key = "end_land",
    dependencies = { "PokermonMaelmc", "Agarmons" },
    name = "终结之地",
    loc_txt = {
        name = "终结之地",
        text = {
            "{C:attention}削弱{}所有{C:hearts}红色牌{}",
        },
    },
    dollars = 5,
    mult = 3,
    boss = { showdown = false, min = 1, max = 100 },
    artist = "Licaiwei",
    boss_colour = HEX("9E2F23"),
    atlas = "lovely_legends",
    prefix_config = { atlas = false },
    pos = { x = 0, y = 1 },
    in_pool = function() return false end,
    set_blind = function(self)
        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.5,
            blocking = false,
            blockable = false,
            func = function()
                queue_notice(localize("lovely_quest_land_enter"), {
                    colour = HEX("9E2F23"),
                })
                return true
            end,
        }))
    end,
    defeat = function(self)
        quests().land_clear = true
        give_quest_reward("bl_lovely_end_land")
    end,
    recalc_debuff = function(self, card)
        return card.playing_card and card.base and
            (card:is_suit("Hearts", true) or card:is_suit("Diamonds", true)) or false
    end,
})

SMODS.Blind({
    key = "primal_sea",
    dependencies = { "PokermonMaelmc", "Agarmons" },
    name = "始源之海",
    loc_txt = {
        name = "始源之海",
        text = {
            "{C:attention}削弱{}所有{C:spades}黑色牌{}",
        },
    },
    dollars = 5,
    mult = 3,
    boss = { showdown = false, min = 1, max = 100 },
    artist = "Licaiwei",
    boss_colour = HEX("174A7C"),
    atlas = "lovely_legends",
    prefix_config = { atlas = false },
    pos = { x = 0, y = 2 },
    in_pool = function() return false end,
    set_blind = function(self)
        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.5,
            blocking = false,
            blockable = false,
            func = function()
                queue_notice(localize("lovely_quest_sea_enter"), {
                    colour = HEX("174A7C"),
                })
                return true
            end,
        }))
    end,
    defeat = function(self)
        quests().sea_clear = true
        give_quest_reward("bl_lovely_primal_sea")
    end,
    recalc_debuff = function(self, card)
        return card.playing_card and card.base and
            (card:is_suit("Spades", true) or card:is_suit("Clubs", true)) or false
    end,
})

local shard_sets = {Tarot="tarot", Planet="planet", poke_item="item", Spectral="spectral"}
local shard_order = {"joker", "tarot", "planet", "item", "spectral"}

local function giratina_shards(st)
    if st.giratina_shards then return st.giratina_shards end
    -- Old joker notices included non-Pokemon, so only carry over verified categories.
    local done = {}
    if st.giratina then
        done = {joker=true, tarot=true, planet=true, item=true}
    else
        for _, id in pairs(shard_sets) do
            if st["giratina_notice_" .. id] then done[id] = true end
        end
    end
    st.giratina_shards = done
    return done
end

local function shard_count(done)
    local count = 0
    for _, id in pairs(shard_sets) do
        if done[id] then count = count + 1 end
    end
    return math.min(3, count) + (done.joker and 1 or 0)
end

local function collect_shards(st)
    local done = giratina_shards(st)
    local function add(id)
        if not id or done[id] then return end
        if id ~= "joker" and shard_count(done) >= (done.joker and 4 or 3) then return end
        done[id] = true
        queue_notice(localize("lovely_quest_giratina_notice_" .. id))
    end
    if not done.joker then
        for _, j in ipairs((G.jokers and G.jokers.cards) or {}) do
            local center = j.config and j.config.center
            if negative(j) and center and center.stage and center.stage ~= "Other" then
                add("joker")
                break
            end
        end
    end
    for _, c in ipairs((G.consumeables and G.consumeables.cards) or {}) do
        if negative(c) and c.ability then add(shard_sets[c.ability.set]) end
    end
    return shard_count(done)
end

local function migrate_quest_notices()
    local st = quests()
    if st.notice_version == 3 then return end
    st.notice_version = 3
    local added = st.added or 0
    local destroyed = st.destroyed or 0
    if added >= 10 then st.life_notice_10 = true end
    if added >= 20 then st.life_notice_20 = true end
    if destroyed >= 10 then st.destruction_notice_10 = true end
    if destroyed >= 20 then st.destruction_notice_20 = true end
    local red_lead, black_lead = color_leads(st)
    if red_lead >= 10 then st.land_notice_10 = true end
    if red_lead >= 20 then st.land_notice_20 = true end
    if black_lead >= 10 then st.sea_notice_10 = true end
    if black_lead >= 20 then st.sea_notice_20 = true end
end

local function check_giratina()
    local st = quests()
    if st.giratina or st.giratina_clear or owns_quest_reward("bl_lovely_distorted_world") then return end
    if collect_shards(st) == 4 then
        st.giratina = true
        queue_notice(localize("lovely_quest_giratina_notice_all"), {
            colour = HEX("C9A227"),
            sound = "lovely_cry_giratina",
        })
        set_next_boss("bl_lovely_distorted_world", nil, { silent = true })
    end
end

local function check_life_destruction()
    local st = quests()
    if st.life or st.destruction or st.life_clear or st.destruction_clear
        or owns_quest_reward("bl_lovely_tree_of_life")
        or owns_quest_reward("bl_lovely_cocoon_of_destruction") then
        return
    end
    local added = st.added or 0
    local destroyed = st.destroyed or 0
    if added >= 10 and not st.life_notice_10 then
        st.life_notice_10 = true
        queue_notice(localize("lovely_quest_life_notice_10"))
    end
    if added >= 20 and not st.life_notice_20 then
        st.life_notice_20 = true
        queue_notice(localize("lovely_quest_life_notice_20"))
    end
    if destroyed >= 10 and not st.destruction_notice_10 then
        st.destruction_notice_10 = true
        queue_notice(localize("lovely_quest_destruction_notice_10"))
    end
    if destroyed >= 20 and not st.destruction_notice_20 then
        st.destruction_notice_20 = true
        queue_notice(localize("lovely_quest_destruction_notice_20"))
    end
    if added >= 30 then
        st.life = true
        queue_notice(localize("lovely_quest_life_notice_30"), {
            sound = "lovely_cry_xerneas",
        })
        set_next_boss("bl_lovely_tree_of_life", nil, { silent = true })
        return
    end
    if destroyed >= 30 then
        st.destruction = true
        queue_notice(localize("lovely_quest_destruction_notice_30"), {
            sound = "lovely_cry_yveltal",
        })
        set_next_boss("bl_lovely_cocoon_of_destruction", nil, { silent = true })
    end
end

local function check_land_sea()
    local st = quests()
    local red_lead, black_lead = color_leads(st)
    migrate_color_notices(st, red_lead, black_lead)
    if st.land or st.sea or st.land_clear or st.sea_clear
        or owns_quest_reward("bl_lovely_end_land")
        or owns_quest_reward("bl_lovely_primal_sea") then
        return
    end
    if red_lead >= 10 and not st.land_notice_10 then
        st.land_notice_10 = true
        queue_notice(localize("lovely_quest_land_notice_10"))
    end
    if red_lead >= 20 and not st.land_notice_20 then
        st.land_notice_20 = true
        queue_notice(localize("lovely_quest_land_notice_20"))
    end
    if black_lead >= 10 and not st.sea_notice_10 then
        st.sea_notice_10 = true
        queue_notice(localize("lovely_quest_sea_notice_10"))
    end
    if black_lead >= 20 and not st.sea_notice_20 then
        st.sea_notice_20 = true
        queue_notice(localize("lovely_quest_sea_notice_20"))
    end
    if red_lead >= 30 then
        st.land = true
        queue_notice(localize("lovely_quest_land_notice_30"), {
            sound = "lovely_cry_groudon",
        })
        set_next_boss("bl_lovely_end_land", nil, { silent = true })
    elseif black_lead >= 30 then
        st.sea = true
        queue_notice(localize("lovely_quest_sea_notice_30"), {
            sound = "lovely_cry_kyogre",
        })
        set_next_boss("bl_lovely_primal_sea", nil, { silent = true })
    end
end

local function check_all()
    if not (G.GAME and G.jokers and G.STAGE == G.STAGES.RUN) then return end
    if type(maelmc_add_quest) ~= "function" then return end
    migrate_quest_notices()
    check_giratina()
    check_life_destruction()
    check_land_sea()
end

local function progress_text(key, done_key, label_key, target)
    local st = quests()
    if st[done_key] then return localize(label_key) .. " ✔" end
    return localize(label_key) .. " " .. tostring(math.min(st[key] or 0, target)) .. "/" .. tostring(target)
end

local function frame_pick(key)
    local salt = _G.__lovely_quest_salt
    if not salt then
        salt = math.floor((os.time() or 0) % 9973)
        _G.__lovely_quest_salt = salt
    end
    local frame = _G.__lovely_frame or 0
    local cache = _G.__lovely_pick_cache
    if cache and cache.frame == frame and cache.key == key then return cache.value end
    local value = ((frame * 131 + salt + #key) % 2) == 1
    _G.__lovely_pick_cache = { frame = frame, key = key, value = value }
    return value
end

local function register_questbook()
    if G._lovely_questbook_added or not maelmc_add_quest then return end
    G._lovely_questbook_added = true

    local designer = function()
        return { name = "Licaiwei", colour = G.C.GOLD or G.C.UI.TEXT_LIGHT }
    end

    maelmc_add_quest({
        name = "lovely_quest_giratina_title",
        atlas = "lovely_legend_quests",
        pos = { x = 0, y = 0 },
        dex = 487,
        display_text = function()
            local st = quests()
            if st.giratina_clear or owns_quest_reward("bl_lovely_distorted_world") then
                return { localize("lovely_quest_giratina_defeat") }
            end
            local done = giratina_shards(st)
            local text = {localize("lovely_quest_giratina_req1") .. " " .. shard_count(done) .. "/4"}
            for _, id in ipairs(shard_order) do
                if done[id] then
                    text[#text + 1] = string.format(localize("lovely_quest_giratina_shard_" .. id), "1")
                end
            end
            if not done.joker and shard_count(done) == 3 then
                text[#text + 1] = string.format(localize("lovely_quest_giratina_shard_joker"), "0")
            end
            return text
        end,
        reward_text = function()
            return { localize("lovely_quest_reward_blind") .. localize("lovely_quest_distorted_name") }
        end,
        reward_atlas = "lovely_legends",
        reward_pos = { x = 0, y = 0 },
        set = "Blind",
        designer = designer,
    })

    maelmc_add_quest({
        name = "lovely_quest_life_title",
        atlas = "lovely_legend_quests",
        pos = function()
            local st = quests()
            local cocoon
            if st.destruction then cocoon = true
            elseif st.life then cocoon = false
            else cocoon = frame_pick("life") end
            if cocoon then return { x = 4, y = 0 } end
            return { x = 3, y = 0 }
        end,
        dex = 716,
        display_text = function()
            local st = quests()
            if st.life_clear or owns_quest_reward("bl_lovely_tree_of_life") then
                return { localize("lovely_quest_life_defeat") }
            end
            if st.destruction_clear or owns_quest_reward("bl_lovely_cocoon_of_destruction") then
                return { localize("lovely_quest_destruction_defeat") }
            end
            local cocoon
            if st.destruction then cocoon = true
            elseif st.life then cocoon = false
            else cocoon = frame_pick("life") end
            if cocoon then
                if st.destruction then return { localize("lovely_quest_life_destruction_line") .. " ✔" } end
                return { localize("lovely_quest_life_destruction_line") .. " " .. tostring(math.min(st.destroyed or 0, 30)) .. "/30" }
            end
            if st.life then return { localize("lovely_quest_life_life_line") .. " ✔" } end
            return { localize("lovely_quest_life_life_line") .. " " .. tostring(math.min(st.added or 0, 30)) .. "/30" }
        end,
        reward_text = function()
            local st = quests()
            local name = localize("lovely_quest_reward_blind")
            local cocoon
            if st.destruction then cocoon = true
            elseif st.life then cocoon = false
            else cocoon = frame_pick("life") end
            if cocoon then
                return { name .. localize("lovely_quest_cocoon_name") }
            end
            return { name .. localize("lovely_quest_tree_name") }
        end,
        reward_atlas = "lovely_legends",
        reward_pos = function()
            local st = quests()
            local cocoon
            if st.destruction then cocoon = true
            elseif st.life then cocoon = false
            else cocoon = frame_pick("life") end
            if cocoon then return { x = 0, y = 4 } end
            return { x = 0, y = 3 }
        end,
        set = "Blind",
        designer = designer,
    })

    maelmc_add_quest({
        name = "lovely_quest_land_title",
        atlas = "lovely_legend_quests",
        pos = function()
            local st = quests()
            local sea
            if st.sea then sea = true
            elseif st.land then sea = false
            else sea = frame_pick("land") end
            if sea then return { x = 2, y = 0 } end
            return { x = 1, y = 0 }
        end,
        dex = 382,
        display_text = function()
            local st = quests()
            if st.sea_clear or owns_quest_reward("bl_lovely_primal_sea") then
                return { localize("lovely_quest_sea_defeat") }
            end
            if st.land_clear or owns_quest_reward("bl_lovely_end_land") then
                return { localize("lovely_quest_land_defeat") }
            end
            local red_lead, black_lead = color_leads(st)
            local diff = math.min(30, math.max(red_lead, black_lead))
            local sea
            if st.sea then sea = true
            elseif st.land then sea = false
            else sea = frame_pick("land") end
            local text = {}
            if sea then
                text[#text + 1] = localize("lovely_quest_land_sea_line")
            else
                text[#text + 1] = localize("lovely_quest_land_land_line")
            end
            text[#text + 1] = " "
            text[#text + 1] = string.format(localize("lovely_quest_land_diff"), diff)
            return text
        end,
        reward_text = function()
            local st = quests()
            local name = localize("lovely_quest_reward_blind")
            local sea
            if st.sea then sea = true
            elseif st.land then sea = false
            else sea = frame_pick("land") end
            if sea then
                return { name .. localize("lovely_quest_sea_name") }
            end
            return { name .. localize("lovely_quest_end_name") }
        end,
        reward_atlas = "lovely_legends",
        reward_pos = function()
            local st = quests()
            local sea
            if st.sea then sea = true
            elseif st.land then sea = false
            else sea = frame_pick("land") end
            if sea then return { x = 0, y = 2 } end
            return { x = 0, y = 1 }
        end,
        set = "Blind",
        designer = designer,
    })
end

if not _G.__lovely_questbook_hook then
    _G.__lovely_questbook_hook = true
    local game_update_ref = Game.update
    local quest_check_clock = 0
    function Game:update(dt)
        _G.__lovely_frame = (_G.__lovely_frame or 0) + 1
        install_notice_stack()
        register_questbook()
        quest_check_clock = quest_check_clock + (dt or 0)
        if quest_check_clock >= 0.15 then
            adapt_book()
            quest_check_clock = 0
            check_all()
        end
        return game_update_ref(self, dt)
    end
end

if not _G.__lovely_quest_ctx_hook then
    _G.__lovely_quest_ctx_hook = true
    local calculate_context_ref = SMODS.calculate_context
    SMODS.calculate_context = function(context, ...)
        if type(context) == "table" and G.GAME then
            if context.playing_card_added and context.cards then
                local st = quests()
                st.added = (st.added or 0) + #context.cards
            end
            if context.after or context.end_of_round or context.setting_blind
                or context.buying_card or context.using_consumeable
                or context.card_added or context.selling_card then
                check_all()
            end
        end
        return calculate_context_ref(context, ...)
    end
end

if not _G.__lovely_quest_dissolve_hook then
    _G.__lovely_quest_dissolve_hook = true
    local start_dissolve_ref = Card.start_dissolve
    function Card:start_dissolve(...)
        if self.playing_card and not self.lovely_destroy_counted and G.GAME then
            self.lovely_destroy_counted = true
            local st = quests()
            st.destroyed = (st.destroyed or 0) + 1
        end
        return start_dissolve_ref(self, ...)
    end
end

return { enabled = true }
