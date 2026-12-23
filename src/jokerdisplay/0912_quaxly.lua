local dict = {}
for _, name in ipairs({"quaxly", "quaxwell", "quaquaval"}) do
    dict["@j_lovely_" .. name] = {
        text = {
            {text = "+", colour = G.C.CHIPS},
            {ref_table = "card.joker_display_values", ref_value = "total", colour = G.C.CHIPS},
        },
        calc_function = function(card)
            local e = card.ability.extra
            card.joker_display_values.total = (e.retained or 0) + (e.dance_chips or 0)
        end,
    }
end
return {dict = dict}
