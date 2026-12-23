local function fmt(v)
    local s = string.format("%.2f", (v or 0) + 1e-9)
    return (s:gsub("0+$", ""):gsub("%.$", ""))
end

local function spade_count()
    local list = (G.hand and G.hand.cards) or {}
    local n = 0
    for _, c in ipairs(list) do
        if c:is_suit("Spades") and not c.debuff then n = n + 1 end
    end
    return n
end

local function build(per_card)
    return {
        text = {
            {
                border_nodes = {
                    { text = "X" },
                    { ref_table = "card.joker_display_values", ref_value = "xm", retrigger_type = "exp" },
                },
                border_colour = G.C.MULT,
            },
        },
        text_config = { colour = G.C.WHITE },
        calc_function = function(card)
            local n = spade_count()
            local base = card.ability.extra[per_card] or 1.25
            card.joker_display_values.xm = fmt(base ^ n)
            card.joker_display_values.disabled = n <= 0
        end,
    }
end

return {
    dict = {
        ["@j_Gem_braviary"] = build("Xmult_multi"),
        ["@j_Gem_hisuian_braviary"] = build("Xmult_multi"),
        ["@j_Gem_rufflet"] = {
            text = {
                { text = "+", colour = G.C.MULT },
                { ref_table = "card.joker_display_values", ref_value = "mult", colour = G.C.MULT },
            },
            calc_function = function(card)
                local n = spade_count()
                local base = card.ability.extra.mult or 2
                card.joker_display_values.mult = n * base
                card.joker_display_values.disabled = n <= 0
            end,
        },
    },
}
