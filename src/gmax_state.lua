-- Some SMODS builds reuse ability tables and no longer match the
-- Agarmons card.lua initializer. Only reset timers across form changes.
local function giant(center)
    return center and center.rarity == "agar_gmax"
end
local function duration()
    return AG and AG.gmax and AG.gmax.default_duration or 3
end

-- Agarmons can receive the end-of-hand callback more than once when several
-- calculate hooks are active. Keep a second, mod-owned hand key so a G-Max
-- card can never lose two turns from one played hand.
if not _G.__lovely_gmax_end_turn_guard and AG and AG.gmax and AG.gmax.end_turn then
    _G.__lovely_gmax_end_turn_guard = true
    local raw_end_turn = AG.gmax.end_turn
    AG.gmax.end_turn = function(card)
        if card and card.ability and card.config and card.config.center
            and card.config.center.rarity == "agar_gmax" then
            local round = G.GAME and G.GAME.round or 0
            local hands = G.GAME and G.GAME.current_round and G.GAME.current_round.hands_played or 0
            local hand_key = tostring(round) .. ":" .. tostring(hands)
            if card.ability.lovely_gmax_end_hand_key == hand_key then return end
            card.ability.lovely_gmax_end_hand_key = hand_key
            if not card.ability.gmax_turns_left or card.ability.gmax_turns_left <= 0 then
                card.ability.gmax_turns_left = duration()
            end
        end
        return raw_end_turn(card)
    end
end

local set = Card.set_ability
function Card:set_ability(center, initial, delay, ...)
    -- Some Pokermon/Steamodded versions can pass nil while rebuilding a card
    -- during UI refresh.  The vanilla setter indexes center immediately.
    if center == nil then return self end
    local old = self.config and self.config.center
    local result = set(self, center, initial, delay, ...)
    local new = self.config and self.config.center
    if old ~= new and (giant(old) or giant(new)) and self.ability then
        self.ability.gmax_last_hand_key = nil
        self.ability.lovely_gmax_end_hand_key = nil
        self.ability.gmax_turns_left = giant(new) and duration() or nil
    end
    return result
end

local load_card = Card.load
function Card:load(...)
    local result = load_card(self, ...)
    local a = self.ability
    if giant(self.config and self.config.center) and a and
        (not a.gmax_turns_left or a.gmax_turns_left <= 0) then
        a.gmax_turns_left = duration()
        a.gmax_last_hand_key = nil
    end
    return result
end

local previous = Game.update_selecting_hand
local elapsed = 0
local function check_hand()
    if not G.hand or not G.jokers or not G.playing_cards or G.OVERLAY_MENU
        or G.SETTINGS.paused or G.CONTROLLER.locked or G.CONTROLLER.dragging.target then return end
    local seen, changed = {}, false
    for i = #G.hand.cards, 1, -1 do
        local c = G.hand.cards[i]
        if not c or seen[c] or c.area ~= G.hand or c.removed or c.REMOVED
            or c.getting_sliced or c.destroyed or c.shattered or (c.dissolve or 0) >= 1 then
            if c then
                print("[Lovemon hand] clean slot="..i.." center="..tostring(c.config and c.config.center_key)
                    .." area="..tostring(c.area and c.area.config and c.area.config.type)
                    .." removed="..tostring(c.removed or c.REMOVED or c.getting_sliced or c.destroyed or c.shattered)
                    .." dissolve="..tostring(c.dissolve))
            end
            table.remove(G.hand.cards, i)
            for k = #G.hand.highlighted, 1, -1 do
                if G.hand.highlighted[k] == c then table.remove(G.hand.highlighted, k) end
            end
            if c and c.area == G.hand then c:remove_from_area() end
            changed = true
        else
            seen[c] = true
            local hidden = c.states and not c.states.visible
            local stuck = c.states and c.states.drag and c.states.drag.is
            if c.playing_card and not c.disable_align and (hidden or stuck) then
                for _, v in ipairs(G.playing_cards) do
                    if v == c then
                        c.states.visible = true
                        c.states.drag.is = false
                        changed = true
                        break
                    end
                end
            end
            local sprite = c.children and c.children.center
            local blank = not sprite or tonumber(c.T and c.T.w or 0) <= 0.01
            if blank or c.facing == "back" then
                print("[Lovemon blank] key=" .. tostring(c.config and c.config.center_key)
                    .. " set=" .. tostring(c.config and c.config.center and c.config.center.set)
                    .. " value=" .. tostring(c.base and c.base.value)
                    .. " suit=" .. tostring(c.base and c.base.suit)
                    .. " facing=" .. tostring(c.facing)
                    .. " sprite=" .. tostring(sprite ~= nil)
                    .. " w=" .. tostring(c.T and c.T.w))
            end
            if blank and c.playing_card then
                pcall(function()
                    c:set_sprites(c.config and c.config.center)
                    c:hard_set_ST(c.T.x, c.T.y)
                end)
                if c.states then c.states.visible = true end
                if c.states and c.states.click then c.states.click.can = true end
                if c.states and c.states.hover then c.states.hover.can = true end
                if c.states and c.states.drag then c.states.drag.can = true end
                changed = true
            end
        end
    end
    if changed then
        G.hand:set_ranks()
        G.hand:align_cards()
    end
end
function Game:update_selecting_hand(dt)
    if G.STATE_COMPLETE and G.STATE==G.STATES.SELECTING_HAND then
        elapsed=elapsed+(dt or 0)
        if elapsed>=0.5 then
            elapsed=0
            check_hand()
        end
    else
        elapsed=0
    end
    return previous(self,dt)
end
