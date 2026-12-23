local lovely_credit_label = "美术："

local function lovely_center(card)
    local center = card and card.config and card.config.center
    if not (center and center.key) then return end
    if not string.find(center.key, "lovely", 1, true) then return end
    if not (center.artist and center.designer) then return end
    if center.artist ~= center.designer then return end
    return center
end

local function credit_row(name, label)
    if type(pokermon) ~= "table" then return end
    if not (pokermon.ui and pokermon.ui.poke_artist_credit) then return end
    local row = pokermon.ui.poke_artist_credit(name)
    if label and row and row.nodes and row.nodes[1] and row.nodes[1].config then
        row.nodes[1].config.text = label
    end
    return row
end

local lovely_card_h_popup = G.UIDEF.card_h_popup
function G.UIDEF.card_h_popup(card)
    local center = card and card.config and card.config.center
    local ret, row
    if center and center.key == "j_maelmc_nihilego" and card.ability and card.ability.lovely_parasitized then
        ret = lovely_card_h_popup(card)
        row = credit_row("Licaiwei")
    elseif lovely_center(card) then
        local artist, designer = center.artist, center.designer
        center.artist, center.designer = nil, nil
        ret = lovely_card_h_popup(card)
        center.artist, center.designer = artist, designer
        row = credit_row(artist, lovely_credit_label)
    else
        return lovely_card_h_popup(card)
    end
    if not row then return ret end
    if ret and ret.nodes and ret.nodes[1] and ret.nodes[1].nodes
        and ret.nodes[1].nodes[1] and ret.nodes[1].nodes[1].nodes
        and ret.nodes[1].nodes[1].nodes[1] and ret.nodes[1].nodes[1].nodes[1].nodes then
        local list = ret.nodes[1].nodes[1].nodes[1].nodes
        list[#list + 1] = row
    end
    return ret
end