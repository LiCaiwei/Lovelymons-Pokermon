return {
    dict = {
        ["@j_lovely_meowscarada"] = {
            text = {
                { text = "重 ", colour = G.C.WHITE },
                { ref_table = "card.joker_display_values", ref_value = "same_type", colour = G.C.WHITE },
            },
            text_config = { colour = G.C.WHITE },
            calc_function = function(card)
                local t = pokermon.get_type(card) or "Grass"
                local n = #pokermon.find_pokemon_type(t)
                card.joker_display_values.same_type = n
                card.joker_display_values.disabled = n <= 0
            end,
            style_function = function(card, text)
                local t = pokermon.get_type(card) or "Grass"
                local colour = pokermon.colours[string.lower(t)]
                if not colour or not text then return false end
                colour = lighten(colour, 0.45)
                local function paint(node)
                    if type(node) ~= "table" then return end
                    if node.config and type(node.config.text) == "string" then
                        node.config.colour = colour
                    end
                    local children = node.children
                    if type(children) == "table" then
                        for _, child in pairs(children) do paint(child) end
                    end
                end
                paint(text)
                return false
            end,
        },
    },
}
