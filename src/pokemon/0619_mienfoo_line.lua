local mienfoo = {
    name = "mienfoo",
    designer = "Licaiwei",
    config = { extra = { dollars = 4, triggers = 0 }, evo_rqmt = 6 },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.dollars, e.triggers or 0, self.config.evo_rqmt } }
    end,
    rarity = 2,
    cost = 4,
    gen = 5,
    stage = "Basic",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = false,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers
            and G.GAME.current_round.hands_played == 0
            and context.scoring_name == "High Card" then
            ease_dollars(e.dollars)
            if not context.blueprint then e.triggers = (e.triggers or 0) + 1 end
            local evo = pokermon.scaling_evo(self, card, context, "j_lovely_mienshao",
                e.triggers or 0, self.config.evo_rqmt)
            return {
                message = evo and evo.message or ("+$" .. e.dollars),
                colour = G.C.MONEY,
            }
        end
        local evo = pokermon.scaling_evo(self, card, context, "j_lovely_mienshao",
            e.triggers or 0, self.config.evo_rqmt)
        if evo then
            return { message = evo.message }
        end
    end,
    attributes = { "economy", "scaling_evo" },
}

local mienshao = {
    name = "mienshao",
    designer = "Licaiwei",
    config = {
        extra = {
            dollars = 4,
            x_mult = 3,
            x_pending = false,
            armed_hand = 0,
        },
    },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return { vars = { e.dollars, e.x_mult } }
    end,
    rarity = "poke_safari",
    cost = 6,
    gen = 5,
    stage = "One",
    ptype = "Fighting",
    blueprint_compat = true,
    perishable_compat = false,
    eternal_compat = true,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.before and context.cardarea == G.jokers
            and G.GAME.current_round.hands_played == 0
            and context.scoring_name == "High Card" then
            ease_dollars(e.dollars)
            ease_hands_played(1, true)
            e.x_pending = true
            e.armed_hand = G.GAME.current_round.hands_played
            return {
                dollars = e.dollars,
                message = "+$" .. e.dollars,
                colour = G.C.MONEY,
            }
        end
        if context.joker_main and e.x_pending
            and G.GAME.current_round.hands_played ~= (e.armed_hand or 0) then
            e.x_pending = false
            return { x_mult = e.x_mult }
        end
        if context.end_of_round and context.game_over == false and context.main_eval
            and not context.blueprint then
            e.x_pending = false
        end
    end,
    attributes = { "economy", "hands", "x_mult" },
}

return {
    name = "Mienfoo Line",
    enabled = true,
    list = { mienfoo, mienshao },
}
