local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function same_type_n(card)
    local t = pokermon.get_type(card)
    if not t then return 0 end
    local list = pokermon.find_pokemon_type(t)
    return list and #list or 0
end

return {
    dict = {
        ["@j_lovely_froakie"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                if (e.mult_v or 1) < 2 then
                    e.mult = math.max(0, (e.mult or 4) - 1)
                    e.mult_v = 2
                end
                local v = e.mult or 3
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_frogadier"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                card.joker_display_values.chips = fmt(e.chips or 30)
                card.joker_display_values.v = fmt(e.mult or 4)
                card.joker_display_values.disabled = (e.chips or 30) <= 0 and (e.mult or 4) <= 0
            end,
        },
        ["@j_lovely_greninja"] = {
            text = {
                { text = "+", colour = G.C.CHIPS },
                { ref_table = "card.joker_display_values", ref_value = "chips", colour = G.C.CHIPS },
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local n = same_type_n(card)
                local chips = (e.chips or 30) * (1 + n)
                local mult = (e.mult or 4) * (1 + n)
                card.joker_display_values.chips = fmt(chips)
                card.joker_display_values.v = fmt(mult)
                card.joker_display_values.disabled = chips <= 0 and mult <= 0
            end,
        },
        ["@j_lovely_mega_greninja"] = {
            text = {
                {
                    border_nodes = {
                        { text = "X" },
                        { ref_table = "card.joker_display_values", ref_value = "xmult", retrigger_type = "exp" },
                    },
                    border_colour = G.C.MULT,
                },
            },
            text_config = { colour = G.C.WHITE },
            calc_function = function(card)
                local e = card.ability.extra or {}
                local x = (e.x_same or 1.3) + (e.x_per_same or 0.1) * same_type_n(card)
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = x <= 1
            end,
        },
        ["@j_lovely_greninja_ash"] = {
            text = {
                {
                    border_nodes = {
                        { text = "X" },
                        { ref_table = "card.joker_display_values", ref_value = "xmult", retrigger_type = "exp" },
                    },
                    border_colour = G.C.MULT,
                },
            },
            text_config = { colour = G.C.WHITE },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local cards = {}
                if G.play and #(G.play.cards or {}) > 0 then
                    cards = G.play.cards
                elseif G.hand and #(G.hand.highlighted or {}) > 0 then
                    cards = G.hand.highlighted
                end
                local total = 1
                local first = cards[1]
                local suit = first and first.base and first.base.suit
                if suit then
                    local flush = #cards > 1
                    for _, c in ipairs(cards) do
                        if not (c.base and c.base.suit == suit) then
                            flush = false
                            break
                        end
                    end
                    local per = flush and (e.x_flush or 1.5) or (e.x_same or 1.2)
                    for i = 2, #cards do
                        local c = cards[i]
                        if c:is_suit(suit) then
                            total = total * per
                        end
                    end
                end
                card.joker_display_values.xmult = fmt(total)
                card.joker_display_values.disabled = total <= 1
            end,
        },
    },
}
