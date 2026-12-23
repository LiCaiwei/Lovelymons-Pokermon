local function xmult_badge(field)
    return {
        border_colour = G.C.MULT,
        border_nodes = {
            { ref_table = "card.joker_display_values", ref_value = field, colour = G.C.WHITE },
        },
    }
end

local dict = {}
for _, name in ipairs({ "scorbunny", "raboot", "cinderace", "gmax_cinderace" }) do
    local gmax = name == "gmax_cinderace"
    dict["@j_lovely_" .. name] = {
        text = {
            { ref_table = "card.joker_display_values", ref_value = "side", colour = G.C.ATTENTION },
            gmax and xmult_badge("total") or { ref_table = "card.joker_display_values", ref_value = "total", colour = G.C.MULT },
        },
        reminder_text = gmax and {
            { ref_table = "card.joker_display_values", ref_value = "next_label", colour = G.C.INACTIVE },
            xmult_badge("gain"),
        } or {
            { ref_table = "card.joker_display_values", ref_value = "gain", colour = G.C.INACTIVE },
        },
        calc_function = function(card)
            local e, v = card.ability.extra, card.joker_display_values
            v.side = localize(e.kick_right and "lovely_kick_right" or "lovely_kick_left") .. " "
            v.total = (gmax and "X" or "+") .. number_format((e.mult or 1) + e.kick_gain)
            v.next_label = localize("lovely_kick_next")
            v.gain = (gmax and "+X" or v.next_label .. "+") .. number_format(e.kick_step * (e.kick_hits + 1))
        end,
    }
end
return { dict = dict }
