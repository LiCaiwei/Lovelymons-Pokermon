local HISUI_TYPHLOSION = "j_poke_hisuian_typhlosion"

local function is_pokemon_joker(c)
    local center = c and c.config and c.config.center
    return center and center.stage ~= nil and c.ability and c.ability.set == "Joker"
end

local hisuian_typhlosion = {
    name = "hisuian_typhlosion",
    inject_prefix = "poke",
    designer = "Licaiwei&Hans",
    config = { extra = { d_size = 1, mult = 16, discard_req = 15, discard_count = 0, Xmult = 0.5, pending_x = false } },
    rarity = "poke_safari",
    cost = 10,
    gen = 2,
    stage = "Two",
    ptype = "Psychic",
    blueprint_compat = false,
    perishable_compat = false,
    eternal_compat = false,
    loc_vars = function(self, info_queue, center)
        local e = (center and center.ability and center.ability.extra) or self.config.extra
        local req = e.discard_req or 15
        local left = math.max(req - (e.discard_count or 0), 0)
        return { vars = { (e.d_size or 1), (e.mult or 16), left, (e.Xmult or 0.5) } }
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.pre_discard and not context.blueprint then
            e.discard_count = (e.discard_count or 0) + 1
            if e.discard_count >= e.discard_req then
                e.discard_count = 0
                local pool = {}
                for _, j in ipairs(G.jokers.cards) do
                    if j ~= card and is_pokemon_joker(j) and not (j.edition and j.edition.negative) then
                        pool[#pool + 1] = j
                    end
                end
                if #pool > 0 then
                    local target = pseudorandom_element(pool, pseudoseed("lovely_hisuian_typhlosion"))
                    target:set_edition({ negative = true }, true)
                    target:juice_up(0.3, 0.5)
                end
                e.pending_x = true
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = localize("lovely_negative_ex"),
                    colour = G.C.DARK_EDITION,
                    instant = true,
                })
            end
        end
        if context.before and context.cardarea == G.jokers and not context.blueprint then
            local left = G.GAME.current_round.discards_left or 0
            local add = e.mult * left
            local xm = e.pending_x and (1 + e.Xmult) or 1
            if add > 0 or xm > 1 then
                card_eval_status_text(card, "extra", nil, nil, nil, {
                    message = localize("lovely_chaos_ex"),
                    colour = G.C.MULT,
                })
            end
        end
        if context.joker_main and not context.blueprint then
            local left = G.GAME.current_round.discards_left or 0
            local add = e.mult * left
            local xm = 1
            if e.pending_x then
                e.pending_x = false
                xm = 1 + e.Xmult
            end
            if add > 0 or xm > 1 then
                return {
                    mult_mod = add,
                    x_mult = xm,
                }
            end
        end
    end,
    add_to_deck = function(self, card, from_debuff)
        G.GAME.round_resets.discards = G.GAME.round_resets.discards + card.ability.extra.d_size
        ease_discard(card.ability.extra.d_size)
    end,
    remove_from_deck = function(self, card, from_debuff)
        G.GAME.round_resets.discards = G.GAME.round_resets.discards - card.ability.extra.d_size
        ease_discard(-card.ability.extra.d_size)
    end,
}

local quilava_center = (SMODS.Centers and SMODS.Centers.j_poke_quilava)
    or (G.P_CENTERS and G.P_CENTERS.j_poke_quilava)
local quilava_calculate = quilava_center and quilava_center.calculate
local quilava_loc_vars = quilava_center and quilava_center.loc_vars

if quilava_center and quilava_calculate and not quilava_center.lovely_zero_round_evo then
    SMODS.Joker:take_ownership("poke_quilava", {
        lovely_zero_round_evo = true,
        loc_vars = function(self, info_queue, card)
            local ret = quilava_loc_vars and quilava_loc_vars(self, info_queue, card) or {}
            ret.key = "j_poke_quilava_alt"
            return ret
        end,
        calculate = function(self, card, context)
            local e = card.ability.extra
            if context.end_of_round and not context.individual and not context.repetition
                and not context.blueprint and context.cardarea == G.jokers then
                if (G.GAME.current_round.discards_used or 0) == 0 then
                    e.zero_rounds = (e.zero_rounds or 0) + 1
                else
                    e.zero_rounds = 0
                end
                if e.zero_rounds >= 4 and not card.debuff and not next(SMODS.find_card("j_poke_everstone")) then
                    e.zero_rounds = 0
                    return {
                        message = pokermon.evolve(card, HISUI_TYPHLOSION),
                    }
                end
            end
            return quilava_calculate(self, card, context)
        end,
    }, true)
end

pokermon.add_to_family("typhlosion", "hisuian_typhlosion")

return {
    name = "HisuianTyphlosionCard",
    enabled = true,
    list = { hisuian_typhlosion },
}
