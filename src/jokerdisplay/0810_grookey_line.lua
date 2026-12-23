local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function set_values(values, mult, chips, xmult)
    values.mult_text = mult and mult > 0 and ("+" .. fmt(mult)) or ""
    values.chips_text = chips and chips > 0 and ("+" .. fmt(chips)) or ""
    values.x_text = xmult and xmult > 1 and ("X" .. fmt(xmult)) or ""
    values.disabled = values.prev == "" and values.mult_text == "" and values.chips_text == "" and values.x_text == ""
end

local function definition(kind)
    local x_color = { G.C.MULT[1], G.C.MULT[2], G.C.MULT[3], 0 }
    return {
        text = {
            { ref_table = "card.joker_display_values", ref_value = "prev", colour = G.C.GOLD },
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
            local _, _, scoring = JokerDisplay.evaluate_hand()
            local prev, hits = e.last_rank, 0
            for _, c in ipairs(scoring or {}) do
                if not c.debuff then
                    local rank = not SMODS.has_no_rank(c) and c:get_id() or nil
                    if rank and rank == prev then hits = hits + 1 end
                    prev = rank
                end
            end
            local labels = {[11]="J",[12]="Q",[13]="K",[14]="A"}
            card.joker_display_values.prev = e.last_rank and ((labels[e.last_rank] or tostring(e.last_rank)) .. " → ") or ""
            set_values(card.joker_display_values, hits * (e.mult or 0), hits * (e.drum_bonus or 0), (e.drum_factor or 1)^hits)
            x_color[4] = card.joker_display_values.x_text ~= "" and 1 or 0
        end,
    }
end

return {
    dict = {
        ["@j_lovely_grookey"] = definition("basic"),
        ["@j_lovely_thwackey"] = definition("basic"),
        ["@j_lovely_rillaboom"] = definition("basic"),
        ["@j_lovely_gmax_rillaboom"] = definition("gmax"),
    },
}
