local TARGET = "j_poke_mega_drampa"

local function patch()
    local center = G and G.P_CENTERS and G.P_CENTERS[TARGET]
    if not center or center.lovely_guard then return end
    center.lovely_guard = true
    local orig_add = center.add_to_deck
    local orig_remove = center.remove_from_deck
    center.add_to_deck = function(self, card, from_debuff)
        if card.lovely_boosters_done then return end
        card.lovely_boosters_done = true
        if orig_add then return orig_add(self, card, from_debuff) end
    end
    center.remove_from_deck = function(self, card, from_debuff)
        if not card.lovely_boosters_done then return end
        card.lovely_boosters_done = nil
        if orig_remove then return orig_remove(self, card, from_debuff) end
    end
end

patch()

if Game and Game.start_run and not lovely_drampa_guard_hook then
    lovely_drampa_guard_hook = true
    local orig_start = Game.start_run
    function Game:start_run(args)
        local r = orig_start(self, args)
        patch()
        return r
    end
end

return {
    name = "MegaDrampaGuard",
    enabled = true,
    list = {},
    family = {},
}
