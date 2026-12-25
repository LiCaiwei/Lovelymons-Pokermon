local function make(name, stage, rarity, cost, gain)
    local first, middle = name == "quaxly", name == "quaxwell"
    local function init(e)
        if not e.dance_hands then
            e.dance_hands, e.dance_chips, e.retained = {}, 0, 0
            e.chip_mod = gain
            if first then e.rounds = 5 end
        end
        -- Reduce energy scaling for the whole family without changing its dance mechanic.
        e.escale = 0.8
        return e
    end
    return {
        name = name, stage = stage, rarity = rarity, cost = cost,
        designer = "Licaiwei&Hans", gen = 9, ptype = "Water",
        blueprint_compat = true, perishable_compat = false, eternal_compat = true,
        lovely_energy_cap = (first or middle) and 3 or nil,
        attributes = {"chips", "passive", first and "round_evo" or middle and "scaling_evo" or nil},
        config = {extra = init({}), evo_rqmt = middle and 4 or nil},
        add_to_deck = function(self, card, from_debuff)
            init(card.ability.extra)
            G.GAME.round_resets.hands = G.GAME.round_resets.hands + 1
            if not from_debuff then ease_hands_played(1) end
        end,
        remove_from_deck = function(self, card)
            G.GAME.round_resets.hands = G.GAME.round_resets.hands - 1
            pokermon.ease_hands_played(-1)
        end,
        load = function(self, card)
            local e = card.ability.extra
            if not e.dance_hands and card.added_to_deck and not card.debuff then
                G.GAME.round_resets.hands = G.GAME.round_resets.hands + 1
            end
            init(e)
        end,
        loc_vars = function(self, queue, card)
            local e = init(card.ability.extra)
            local rows = {}
            for i, key in ipairs(e.dance_hands) do
                local row = math.min(6, math.ceil(i / 2))
                local label = localize(key, "poker_hands")
                rows[row] = rows[row] and rows[row] .. " / " .. label or label
            end
            queue[#queue+1] = {set = "Other", key = "lovely_dance_" .. #rows, vars = rows}
            return {vars = {e.chip_mod, e.retained + e.dance_chips,
                first and e.rounds or middle and (self.config.evo_rqmt or 4) or e.retained}}
        end,
        calculate = function(self, card, ctx)
            local e = init(card.ability.extra)
            if ctx.joker_main then
                local chips = e.retained + e.dance_chips
                if chips > 0 then return {chips = chips} end
                return
            end
            if ctx.blueprint or ctx.retrigger_joker then return end
            if ctx.before and ctx.scoring_name then
                local key = ctx.scoring_name
                for _, seen in ipairs(e.dance_hands) do
                    if seen == key then return end
                end
                local stats = G.GAME.hands[key]
                if stats and (stats.played_this_round or 0) > 1 then return end
                e.dance_hands[#e.dance_hands+1] = key
                e.dance_chips = e.dance_chips + e.chip_mod
                if middle and #e.dance_hands >= 4 then e.dance_ready = true end
            end
            if ctx.end_of_round and ctx.main_eval and not ctx.individual and not ctx.repetition then
                if not first and not middle and not ctx.game_over then
                    e.retained = e.retained + e.dance_chips / 10
                end
                e.dance_chips, e.dance_hands = 0, {}
            end
            if first then
                return pokermon.level_evo(self, card, ctx, "j_lovely_quaxwell")
            elseif middle and ctx.evolution then
                local result = pokermon.scaling_evo(self, card, ctx, "j_lovely_quaquaval", e.dance_ready and 4 or 0, 4)
                e.dance_ready = nil
                return result
            end
        end,
    }
end

return {name = "Quaxly Family", enabled = true, list = {
    make("quaxly", "Basic", 1, 4, 45),
    make("quaxwell", "One", 2, 6, 90),
    make("quaquaval", "Two", 2, 8, 135),
}}
