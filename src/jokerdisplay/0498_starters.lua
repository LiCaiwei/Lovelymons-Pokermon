local function rank_value(c)
    if not c or c.debuff or not c.base then return 0 end
    if SMODS.has_no_rank and SMODS.has_no_rank(c) then return 0 end
    return c.base.nominal or 0
end

local function leftmost_value()
    local cards = G.hand and G.hand.cards or {}
    return rank_value(cards[1])
end

local function all_held_values()
    local total, twos = 0, 0
    local seen = {}

    local function add_cards(cards)
        for _, c in ipairs(cards or {}) do
            if not seen[c] then
                seen[c] = true
                local value = rank_value(c)
                if value > 0 then
                    total = total + value
                    if c.base.id == 2 then twos = twos + 1 end
                end
            end
        end
    end

    add_cards(G.hand and G.hand.cards)
    add_cards(G.play and G.play.cards)
    return total, twos
end

local function tepig_def(multiplier)
    return {
        text = {
            { text = "+", colour = G.C.MULT },
            { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
        },
        text_config = { colour = G.C.MULT },
        calc_function = function(card)
            local value = leftmost_value() * multiplier
            card.joker_display_values.mult_text = tostring(value)
            card.joker_display_values.disabled = value <= 0
        end,
    }
end

local function emboar_def()
    return {
        text = {
            { text = "+", colour = G.C.MULT },
            { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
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
            local value = leftmost_value() * (e.mult_per_rank or 2)
            local x = 1 + (e.lower_count or 0) * (e.x_per_lower or 0.1)
            card.joker_display_values.mult_text = tostring(value)
            card.joker_display_values.xmult = tostring(x)
            card.joker_display_values.disabled = value <= 0 and x <= 1
        end,
    }
end

local function mega_emboar_def()
    return {
        text = {
            { text = "+", colour = G.C.MULT },
            { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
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
            local total, twos = all_held_values()
            local x = (e.x_per_two or 2) ^ twos
            card.joker_display_values.mult_text = tostring(total)
            card.joker_display_values.xmult = tostring(x)
            card.joker_display_values.disabled = total <= 0 and x <= 1
        end,
    }
end

local function is_hazard(c)
    return c and SMODS.has_enhancement(c, "m_poke_hazard")
end

local function play_cards()
    if G.play and #(G.play.cards or {}) > 0 then return G.play.cards end
    if G.hand and #(G.hand.highlighted or {}) > 0 then return G.hand.highlighted end
    return {}
end

local function hazard_neighbours(cards, i)
    local n = 0
    if is_hazard(cards[i - 1]) then n = n + 1 end
    if is_hazard(cards[i + 1]) then n = n + 1 end
    return n
end

local oshawott_def = {
    text = {
        { text = "+", colour = G.C.MULT },
        { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
    },
    text_config = { colour = G.C.MULT },
    calc_function = function(card)
        local e = (card.ability and card.ability.extra) or {}
        local n = 0
        for _, c in ipairs(play_cards()) do
            if is_hazard(c) then n = n + 1 end
        end
        local v = n * (e.mult or 0)
        card.joker_display_values.mult_text = tostring(v)
        card.joker_display_values.disabled = v <= 0
    end,
}

local dewott_def = {
    text = {
        { text = "+", colour = G.C.MULT },
        { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
    },
    text_config = { colour = G.C.MULT },
    calc_function = function(card)
        local e = (card.ability and card.ability.extra) or {}
        if not e.mult_v2 then
            e.mult = math.max(0, (e.mult or 10) - 5)
            e.mult_v2 = true
        end
        local cards = play_cards()
        local n = 0
        for _, c in ipairs(cards) do
            if is_hazard(c) then n = n + 1 end
        end
        local v = n * (e.mult or 0)
        card.joker_display_values.mult_text = tostring(v)
        card.joker_display_values.disabled = v <= 0
    end,
}

local samurott_def = {
    text = {
        {
            border_nodes = {
                { text = "X" },
                { ref_table = "card.joker_display_values", ref_value = "xmult", retrigger_type = "exp" },
            },
            border_colour = G.C.MULT,
        },
        { text = "+", colour = G.C.MULT },
        { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
    },
    text_config = { colour = G.C.WHITE },
    calc_function = function(card)
        local e = (card.ability and card.ability.extra) or {}
        if not e.samurott_mult_v2 then
            e.mult = math.max(0, (e.mult or 10) - 5)
            e.samurott_mult_v2 = true
        end
        local cards = play_cards()
        local hits, xhits = 0, 0
        for i, c in ipairs(cards) do
            local nb = hazard_neighbours(cards, i)
            if is_hazard(c) then
                hits = hits + 1
            elseif nb >= 2 then
                xhits = xhits + 1 + nb
            end
        end
        local mult = hits * (e.mult or 0)
        local x = (e.Xmult or 1) ^ xhits
        card.joker_display_values.mult_text = tostring(mult)
        card.joker_display_values.xmult = tostring(x)
        card.joker_display_values.disabled = (mult <= 0) and (x <= 1)
    end,
}

local hisuian_samurott_def = {
    text = {
        {
            border_nodes = {
                { text = "X" },
                { ref_table = "card.joker_display_values", ref_value = "xmult", retrigger_type = "exp" },
            },
            border_colour = G.C.MULT,
        },
        { text = "+", colour = G.C.MULT },
        { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
    },
    text_config = { colour = G.C.WHITE },
    calc_function = function(card)
        local e = (card.ability and card.ability.extra) or {}
        local mult = e.mult or 0
        local x = 1 + (e.x_round or 0)
        card.joker_display_values.mult_text = tostring(mult)
        card.joker_display_values.xmult = tostring(x)
        card.joker_display_values.disabled = (mult == 0) and (x <= 1)
    end,
}

return {
    dict = {
        ["@j_lovely_tepig"] = tepig_def(1),
        ["@j_lovely_pignite"] = tepig_def(2),
        ["@j_lovely_emboar"] = emboar_def(),
        ["@j_lovely_mega_emboar"] = mega_emboar_def(),
        ["@j_lovely_oshawott"] = oshawott_def,
        ["@j_lovely_dewott"] = dewott_def,
        ["@j_lovely_samurott"] = samurott_def,
        ["@j_lovely_hisuian_samurott"] = hisuian_samurott_def,
    },
}
