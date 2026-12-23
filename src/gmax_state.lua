-- Some SMODS builds reuse ability tables and no longer match the
-- Agarmons card.lua initializer. Only reset timers across form changes.
local function giant(center)
    return center and center.rarity == "agar_gmax"
end
local function duration()
    return AG and AG.gmax and AG.gmax.default_duration or 3
end
local set = Card.set_ability
function Card:set_ability(center, initial, delay, ...)
    local old = self.config and self.config.center
    local result = set(self, center, initial, delay, ...)
    local new = self.config and self.config.center
    if old ~= new and (giant(old) or giant(new)) and self.ability then
        self.ability.gmax_last_hand_key = nil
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

-- Inspect only a settled hand in a run with the Hatterene line.
-- Do not draw, remove or create cards, or change their rank or facing.
local previous = Game.update_selecting_hand
local elapsed = 0
local reported = setmetatable({}, {__mode="k"})
local function check_hand()
    if not G.hand or not G.jokers or not G.playing_cards or G.OVERLAY_MENU
        or G.SETTINGS.paused or G.CONTROLLER.locked or G.CONTROLLER.dragging.target then return end
    local relevant=false
    for _,j in ipairs(G.jokers.cards) do
        local k=j.config.center.key
        if k=="j_lovely_gmax_hatterene" or k=="j_lovely_hatterene" or k=="j_lovely_hattrem" then
            relevant=true
            break
        end
    end
    if not relevant then return end
    local seen, changed, repeats = {}, false, {}
    for i,c in ipairs(G.hand.cards) do
        local duplicate = seen[c]
        seen[c]=true
        if duplicate and c.area==G.hand then repeats[#repeats+1]=i end
        local orphan = c.area~=G.hand
        local hidden = not c.states.visible
        local stuck = c.states.drag.is or c.disable_align
        local invalid = c.removed or c.REMOVED or c.getting_sliced or c.destroyed or c.shattered
        if duplicate or orphan or hidden or stuck or invalid or (c.dissolve or 0)>=1 then
            if not reported[c] then
                print("[Lovemon hand] slot="..i.." center="..tostring(c.config.center_key)
                    .." duplicate="..tostring(duplicate).." area="..tostring(c.area and c.area.config and c.area.config.type)
                    .." visible="..tostring(c.states.visible).." drag="..tostring(c.states.drag.is)
                    .." alignDisabled="..tostring(c.disable_align).." removed="..tostring(invalid)
                    .." dissolve="..tostring(c.dissolve))
                reported[c]=true
            end
            if not duplicate and not orphan and not invalid and c.playing_card and not c.disable_align
                and (c.dissolve or 0)==0 and (hidden or c.states.drag.is) then
                for _,v in ipairs(G.playing_cards) do
                    if v==c then
                        c.states.visible=true
                        c.states.drag.is=false
                        changed=true
                        break
                    end
                end
            end
        end
    end
    -- Only reconcile duplicate slots when the registry identifies exactly
    -- the same number of missing hand members. Never change another area.
    if #repeats>0 then
        local missing={}
        for _,c in ipairs(G.playing_cards) do
            if c.area==G.hand and c.parent==G.hand and not seen[c] and c.playing_card
                and not (c.removed or c.REMOVED or c.destroyed or c.shattered or c.getting_sliced) then
                seen[c]=true
                missing[#missing+1]=c
            end
        end
        if #missing==#repeats then
            for i,slot in ipairs(repeats) do G.hand.cards[slot]=missing[i] end
            changed=true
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
