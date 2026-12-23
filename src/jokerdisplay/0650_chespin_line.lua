local function fmt(n)
    local v = string.format("%.2f", (n or 0) + 1e-9)
    return (v:gsub("0+$", ""):gsub("%.$", ""))
end

local function play_info()
    if G.play and G.play.cards and G.play.cards[1] then
        return #G.play.cards, G.hand and #G.hand.cards or 0, G.play.cards
    end

    local selected = G.hand and G.hand.highlighted or {}
    local total = G.hand and #G.hand.cards or 0
    return #selected, math.max(0, total - #selected), selected
end

local function chips_of(cards)
    local total = 0
    for _, c in ipairs(cards or {}) do
        if c.get_chip_bonus then
            total = total + (c:get_chip_bonus() or 0)
        end
    end
    return total
end

local function set_values(card, chips_value, mult_value)
    local values = card.joker_display_values
    chips_value = chips_value or 0
    mult_value = mult_value or 0
    values.chips_text = chips_value > 0 and ("+" .. fmt(chips_value)) or ""
    values.mult_text = mult_value > 0 and ("+" .. fmt(mult_value)) or ""
    values.disabled = chips_value <= 0 and mult_value <= 0
end

local function gap_def(kind)
    return {
        text = {
            { ref_table = "card.joker_display_values", ref_value = "chips_text", colour = G.C.CHIPS },
            { ref_table = "card.joker_display_values", ref_value = "mult_text", colour = G.C.MULT },
        },
        calc_function = function(card)
            local e = card.ability and card.ability.extra or {}
            local played, held, cards = play_info()
            local gap = held - played
            local chips_value = 0
            local mult_value = 0

            if kind == "chespin" and gap > 0 then
                chips_value = played * (e.bonus or 5)
            elseif kind == "quilladin" and gap > 0 then
                chips_value = played * gap * (e.per or 3)
            elseif kind == "chesnaught" then
                if gap > 0 then
                    chips_value = played * gap * (e.less_per or 3)
                elseif played > held then
                    mult_value = chips_of(cards) * (e.more_rate or 0.25)
                end
            elseif kind == "mega" then
                if played ~= held then
                    chips_value = played * math.abs(played - held) * (e.diff_per or 5)
                elseif played > 0 then
                    mult_value = chips_of(cards) * (e.equal_rate or 1)
                end
            end

            set_values(card, chips_value, mult_value)
        end,
    }
end

return {
    dict = {
        ["@j_lovely_chespin"] = gap_def("chespin"),
        ["@j_lovely_quilladin"] = gap_def("quilladin"),
        ["@j_lovely_chesnaught"] = gap_def("chesnaught"),
        ["@j_lovely_mega_chesnaught"] = gap_def("mega"),
    },
}
