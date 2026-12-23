local CAP_SLOTS = 6
local DESC_KEY = "sleeve_lovely_ubercombo"

local UBER_DECK = "b_agar_uberdeck"
local UBER_SLEEVE = "sleeve_agar_ubersleeve"
local STARTER_DECK = "b_lovely_starter"
local STARTER_SLEEVE = "sleeve_lovely_starter"

-- Steamodded dev builds can refresh dynamic mod-list areas during startup,
-- before an overlay menu exists. Skip that one refresh; the next update with
-- an overlay will rebuild it normally instead of indexing nil.
if not _G.__lovely_smods_overlay_guard and SMODS and SMODS.GUI
    and SMODS.GUI.DynamicUIManager and SMODS.GUI.DynamicUIManager.updateDynamicAreas then
    _G.__lovely_smods_overlay_guard = true
    local raw_update_dynamic = SMODS.GUI.DynamicUIManager.updateDynamicAreas
    SMODS.GUI.DynamicUIManager.updateDynamicAreas = function(ui_definitions, ...)
        if not G or not G.OVERLAY_MENU then return end
        return raw_update_dynamic(ui_definitions, ...)
    end
end

local function lovely_is_combo(deck_key, sleeve_key)
    if not deck_key or not sleeve_key then return false end
    return (deck_key == UBER_DECK and sleeve_key == STARTER_SLEEVE)
        or (deck_key == STARTER_DECK and sleeve_key == UBER_SLEEVE)
end

local function lovely_run_deck_key()
    local back = G.GAME and G.GAME.selected_back
    if back and back.effect and back.effect.center then
        return back.effect.center.key
    end
    return nil
end

local function lovely_combo_active()
    return G.GAME and G.GAME.lovely_uber_combo == true
end

local function lovely_defer(func)
    if AG and AG.defer then
        AG.defer(func)
    else
        G.E_MANAGER:add_event(Event({
            func = function()
                func()
                return true
            end
        }))
    end
end

local function pin_slots()
    if not lovely_combo_active() then return end
    G.GAME.starting_params.joker_slots = CAP_SLOTS
    if G.jokers and G.jokers.config then G.jokers.config.card_limit = CAP_SLOTS end
end

local function open_legendary_pack()
    local center = G.P_CENTERS["p_agar_uber_pack"]
    if not center then return false end
    center.config = center.config or {}
    center.config.extra = 3
    center.config.choose = 1
    local size = 3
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
    local skip_anim = AG ~= nil
    if skip_anim then AG.skip_booster_animation = true end
    G.E_MANAGER:add_event(Event({
        func = function()
            local booster = SMODS.create_card { key = "p_agar_uber_pack", area = G.play }
            booster.states.visible = false
            booster.T.x = G.play.T.x + G.play.T.w / 2 - G.CARD_W * 1.27 / 2
            booster.T.y = G.play.T.y + G.play.T.h / 2 - G.CARD_H * 1.27 / 2
            booster.T.w = G.CARD_W * 1.27
            booster.T.h = G.CARD_H * 1.27
            booster.cost = 0
            booster.from_tag = true
            G.FUNCS.use_card({ config = { ref_table = booster } })
            if skip_anim then
                G.E_MANAGER:add_event(Event({
                    func = function()
                        AG.skip_booster_animation = false
                        return true
                    end
                }))
            end
            return true
        end
    }))
    return true
end

local function start_combo()
    if lovely_combo_active() then return end
    G.GAME.lovely_uber_combo = true
    G.GAME.lovely_uber_stage = 1
    local params = G.GAME.starting_params
    params.hands = params.hands - 1
    params.discards = params.discards - 1
    pin_slots()
    lovely_defer(function()
        lovely_defer(function()
            pin_slots()
            if not open_legendary_pack() then
                G.GAME.lovely_uber_stage = 2
                if _G.lovely_offer_starter then _G.lovely_offer_starter() end
            end
        end)
    end)
end

local function wrap_deck(key)
    local center = G.P_CENTERS[key]
    if not center then
        print("[Lovemon] 找不到牌组 " .. key .. "，双牌组兼容未挂载")
        return
    end
    local apply_ref = center.apply
    center.apply = function(self, ...)
        if lovely_is_combo(key, G.GAME and G.GAME.selected_sleeve) and not lovely_combo_active() then
            start_combo()
            return
        end
        if apply_ref then return apply_ref(self, ...) end
    end
end

local function wrap_sleeve(key)
    if not (CardSleeves and CardSleeves.Sleeve) then return end
    local center = CardSleeves.Sleeve:get_obj(key)
    if not center then
        print("[Lovemon] 找不到牌套 " .. key .. "，双牌组兼容未挂载")
        return
    end
    local apply_ref = center.apply
    center.apply = function(self, ...)
        if lovely_is_combo(lovely_run_deck_key(), key) then
            if not lovely_combo_active() then start_combo() end
            return
        end
        if apply_ref then return apply_ref(self, ...) end
    end
    local loc_ref = center.loc_vars
    center.loc_vars = function(self, info_queue, card)
        local deck_key = self.get_current_deck_key and self.get_current_deck_key() or nil
        if lovely_is_combo(deck_key, key) then
            return { key = DESC_KEY, name_key = key }
        end
        return loc_ref and loc_ref(self, info_queue, card) or nil
    end
end

if not _G.__lovely_uber_combo_hooks then
    _G.__lovely_uber_combo_hooks = true

    local end_consumeable_ref = G.FUNCS.end_consumeable
    G.FUNCS.end_consumeable = function(e, delayfac)
        local ret = end_consumeable_ref(e, delayfac)
        if lovely_combo_active() and G.GAME.lovely_uber_stage == 1 then
            G.GAME.lovely_uber_stage = 2
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.8,
                func = function()
                    if _G.lovely_offer_starter then _G.lovely_offer_starter() end
                    return true
                end
            }))
        end
        return ret
    end

    local game_update_ref = Game.update
    function Game:update(dt)
        game_update_ref(self, dt)
        if lovely_combo_active() and G.jokers and G.jokers.config and G.jokers.config.card_limit ~= CAP_SLOTS then
            G.jokers.config.card_limit = CAP_SLOTS
        end
    end
end

local function hook_centers()
    if _G.__lovely_uber_combo_wrapped then return end
    if not (G.P_CENTERS and G.P_CENTERS[UBER_DECK] and G.P_CENTERS[STARTER_DECK]) then return end
    if not (CardSleeves and CardSleeves.Sleeve and CardSleeves.Sleeve.get_obj) then return end
    if not CardSleeves.Sleeve:get_obj(UBER_SLEEVE) then return end
    if not CardSleeves.Sleeve:get_obj(STARTER_SLEEVE) then return end
    _G.__lovely_uber_combo_wrapped = true
    wrap_deck(UBER_DECK)
    wrap_deck(STARTER_DECK)
    wrap_sleeve(UBER_SLEEVE)
    wrap_sleeve(STARTER_SLEEVE)
end

if not _G.__lovely_uber_combo_inject then
    _G.__lovely_uber_combo_inject = true
    local inject_ref = SMODS.injectItems
    function SMODS.injectItems(...)
        local ret = inject_ref(...)
        hook_centers()
        return ret
    end
end

hook_centers()
