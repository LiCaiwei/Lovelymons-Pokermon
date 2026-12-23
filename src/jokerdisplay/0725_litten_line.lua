local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function rank_of(c)
    if not c then return nil end
    if SMODS.has_no_rank and SMODS.has_no_rank(c) then return nil end
    local id = c:get_id()
    if type(id) ~= "number" or id <= 0 then return nil end
    return id
end

local function hand_info()
    if not (JokerDisplay and JokerDisplay.evaluate_hand) then return "Unknown", {} end
    local cards = JokerDisplay.current_hand
    local text, _, scoring = JokerDisplay.evaluate_hand(cards)
    return text or "Unknown", (cards and #cards > 0 and cards) or scoring or {}
end

local function pair_info(cards)
    local counts = {}
    local active_counts = {}
    for _, c in ipairs(cards or {}) do
        local id = rank_of(c)
        if id then
            counts[id] = (counts[id] or 0) + 1
            if not c.debuff then
                active_counts[id] = (active_counts[id] or 0) + 1
            end
        end
    end
    local ranks = {}
    for id, n in pairs(counts) do
        if n >= 2 then ranks[#ranks + 1] = id end
    end
    if #ranks ~= 2 then return nil end
    table.sort(ranks)
    return ranks[1], ranks[2], active_counts[ranks[1]] or 0, active_counts[ranks[2]] or 0
end

local function pair_rank_gap(low_rank, high_rank)
    local function rank_value(rank)
        if rank >= 11 and rank <= 13 then return 10 end
        if rank == 14 then return 11 end
        return rank
    end

    return math.max(0, rank_value(high_rank) - rank_value(low_rank))
end

local function set_values(values, mult, chips, xmult)
    values.mult_text = mult and mult > 0 and ("+" .. fmt(mult)) or ""
    values.chips_text = chips and chips > 0 and ("+" .. fmt(chips)) or ""
    values.x_text = xmult and xmult > 1 and ("X" .. fmt(xmult)) or ""
    values.disabled = values.mult_text == "" and values.chips_text == "" and values.x_text == ""
end

local function definition(kind)
    local x_color = { G.C.MULT[1], G.C.MULT[2], G.C.MULT[3], 0 }
    return {
        text = {
            { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
            { ref_table = "card.joker_display_values", ref_value = "chips_text", colour = G.C.CHIPS },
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
            local mult, chips, xmult = 0, 0, 1
            if text == "Two Pair" then
                local low, high, low_n, high_n = pair_info(scoring)
                if high then
                    mult = high_n * (e.high_mult or 0)
                end
                if kind ~= "litten" and low then
                    chips = low_n * (e.low_chips or 0)
                end
                if kind == "incineroar" and low and high then
                    xmult = 1 + pair_rank_gap(low, high) * (e.x_per_rank or 0)
                end
            end
            set_values(card.joker_display_values, mult, chips, xmult)
            x_color[4] = card.joker_display_values.x_text ~= "" and 1 or 0
        end,
    }
end

return {
    dict = {
        ["@j_lovely_litten"] = definition("litten"),
        ["@j_lovely_torracat"] = definition("torracat"),
        ["@j_lovely_incineroar"] = definition("incineroar"),
    },
}
