local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function is_tarot(c)
    return c and c.ability and c.ability.set == 'Tarot'
end

local function tarot_held()
    local n = 0
    for _, c in ipairs((G.consumeables and G.consumeables.cards) or {}) do
        if is_tarot(c) then n = n + 1 end
    end
    return n
end

return {
    dict = {
        ["@j_lovely_fennekin"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = tarot_held() * (e.mult or 8)
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_braixen"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "v", colour = G.C.MULT },
            },
            calc_function = function(card)
                local e = card.ability and card.ability.extra or {}
                local v = tarot_held() * (e.mult or 8)
                card.joker_display_values.v = fmt(v)
                card.joker_display_values.disabled = v <= 0
            end,
        },
        ["@j_lovely_delphox"] = {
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
                local n = tarot_held()
                local x = n > 0 and ((e.x_mult or 1.5) ^ n) or 1
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = x <= 1
            end,
        },
        ["@j_lovely_mega_delphox"] = {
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
                local x = e.x_mult or 1
                card.joker_display_values.xmult = fmt(x)
                card.joker_display_values.disabled = x <= 1
            end,
        },
    },
}
