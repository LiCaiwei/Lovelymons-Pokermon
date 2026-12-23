local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function rank_of(c)
    if not c or c.debuff then return nil end
    if SMODS.has_no_rank and SMODS.has_no_rank(c) then return nil end
    local id = c:get_id()
    if type(id) ~= "number" or id <= 0 then return nil end
    return id
end

local function hand_info()
    if not (JokerDisplay and JokerDisplay.evaluate_hand) then return "Unknown", {} end
    local text, _, scoring = JokerDisplay.evaluate_hand()
    return text or "Unknown", scoring or {}
end

local function same_held(card)
    local id = rank_of(card)
    if not id then return 0 end
    local selected = {}
    if G.hand and G.hand.highlighted then
        for _, c in ipairs(G.hand.highlighted) do selected[c] = true end
    end
    local n = 0
    for _, c in ipairs((G.hand and G.hand.cards) or {}) do
        if c ~= card and not selected[c] and rank_of(c) == id then n = n + 1 end
    end
    return n
end

local function set_values(values, mult, xmult, chips)
    values.mult_text = mult and mult > 0 and ("+" .. fmt(mult)) or ""
    values.x_text = xmult and xmult > 1 and ("X" .. fmt(xmult)) or ""
    values.chips_text = chips and chips > 0 and ("+" .. fmt(chips)) or ""
    values.disabled = values.mult_text == "" and values.x_text == "" and values.chips_text == ""
end

local function simple_def(kind)
    local x_color = { G.C.MULT[1], G.C.MULT[2], G.C.MULT[3], 0 }
    return {
        text = {
            { ref_table = "card.joker_display_values", ref_value = "chips_text", colour = G.C.CHIPS },
            { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
            {
                border_nodes = {
                    { ref_table = "card.joker_display_values", ref_value = "x_text" },
                },
                border_colour = x_color,
            },
        },
        text_config = { colour = G.C.WHITE },
        calc_function = function(card)
            local e = card.ability and card.ability.extra or {}
            local text, scoring = hand_info()
            local mult, xmult, chips = 0, 1, 0

            if kind == "rowlet" and text == "High Card" then
                mult = e.mult or 10
            elseif kind == "dartrix" then
                if text == "High Card" then
                    mult = e.perma_mult or 3
                elseif text == "Three of a Kind" then
                    xmult = (e.x_mult or 1.3) ^ #scoring
                end
            elseif kind == "decidueye" then
                if text == "High Card" then mult = e.perma_mult or 5 end
                for _, c in ipairs(scoring) do
                    local n = same_held(c)
                    if n > 0 then xmult = xmult * (1 + n * (e.x_per_same or 0.3)) end
                end
            elseif kind == "hisui" and text == "Three of a Kind" then
                chips = e.chips or 30
                mult = e.mult or 10
                xmult = e.x_mult or 4
            end

            card.joker_display_values.x_value = fmt(xmult)
            set_values(card.joker_display_values, mult, xmult > 1 and xmult or nil, chips)
            x_color[4] = card.joker_display_values.x_text ~= "" and 1 or 0
        end,
    }
end

return {
    dict = {
        ["@j_lovely_rowlet"] = simple_def("rowlet"),
        ["@j_lovely_dartrix"] = simple_def("dartrix"),
        ["@j_lovely_decidueye"] = simple_def("decidueye"),
        ["@j_lovely_hisuian_decidueye"] = simple_def("hisui"),
    },
}
