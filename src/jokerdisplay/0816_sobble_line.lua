local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function chance_text(e, kind)
    local denominator = e.chance or 15
    local numerator = 1 + (e.plus_odds or 0)
    local fails = e.fails or 0
    if kind == "gmax" then
        numerator = numerator * (2 ^ fails)
    elseif kind ~= "sobble" then
        numerator = numerator + fails
    end
    numerator = math.min(denominator, numerator)
    return numerator .. "/" .. denominator
end

local function set_values(values, chance, mult, xmult)
    values.chance_text = chance or ""
    values.mult_text = mult and ("+" .. fmt(mult)) or ""
    values.x_text = xmult and ("X" .. fmt(xmult)) or ""
    values.disabled = values.mult_text == "" and values.x_text == ""
end

local function definition(kind)
    local x_color = { G.C.MULT[1], G.C.MULT[2], G.C.MULT[3], 0 }
    return {
        text = {
            { ref_table = "card.joker_display_values", ref_value = "chance_text", colour = G.C.GREEN },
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
            if kind == "sobble" then
                set_values(card.joker_display_values, chance_text(e, kind), e.mult or 20)
            elseif kind == "drizzile" then
                set_values(card.joker_display_values, chance_text(e, kind), e.mult or 20)
            elseif kind == "inteleon" then
                set_values(card.joker_display_values, chance_text(e, kind), e.mult or 20, e.xmult or 1.5)
            else
                set_values(card.joker_display_values, chance_text(e, kind), nil, e.xmult or 5)
            end
            x_color[4] = card.joker_display_values.x_text ~= "" and 1 or 0
        end,
    }
end

return {
    dict = {
        ["@j_lovely_sobble"] = definition("sobble"),
        ["@j_lovely_drizzile"] = definition("drizzile"),
        ["@j_lovely_inteleon"] = definition("inteleon"),
        ["@j_lovely_gmax_inteleon"] = definition("gmax"),
    },
}
