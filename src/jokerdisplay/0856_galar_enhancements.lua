local dict={}
local function fmt(x)
    return (string.format("%.2f",x):gsub("0+$",""):gsub("%.$",""))
end
local function display(wild,i)
    local nodes={}
    if i<4 then
        nodes[1]={ref_table="card.joker_display_values",ref_value="bonus",colour=wild and G.C.CHIPS or G.C.MULT}
    end
    if i>=3 then
        nodes[#nodes+1]={border_colour=G.C.MULT,border_nodes={
            {ref_table="card.joker_display_values",ref_value="factor",colour=G.C.WHITE}}}
    end
    local random=i==4 and not wild
    local reminder=random and {{ref_table="card.joker_display_values",ref_value="rolls",colour=G.C.ATTENTION}} or nil
    return {text=nodes,reminder_text=reminder,calc_function=function(card)
        local a,v=card.ability.extra,card.joker_display_values
        local _,_,scoring=JokerDisplay.evaluate_hand()
        local count,mirrors=0,0
        local convert=0
        local protected=false
        for _,j in ipairs(G.jokers and G.jokers.cards or {}) do
            if not j.debuff then
                local key=j.config.center.key
                if key=="j_lovely_hatterene" or key=="j_lovely_gmax_hatterene" then protected=true end
                if key=="j_lovely_hatterene" then convert=math.max(convert,2)
                elseif key=="j_lovely_hattrem" then convert=math.max(convert,1) end
            end
        end
        if G.GAME.current_round.hands_played~=0 then convert=0 end
        local flipped={}
        for _,c in ipairs(scoring or {}) do
            if convert<=0 then break end
            if c.config.center==G.P_CENTERS.c_base then
                flipped[c]=true
                convert=convert-1
            end
        end
        for _,c in ipairs(scoring or {}) do
            if not c.debuff or protected then
                local times=c.debuff and 1 or JokerDisplay.calculate_card_triggers(c,scoring)
                if c.debuff then mirrors=mirrors+times end
                local match
                if i==4 then match=true
                elseif wild then match=flipped[c] or SMODS.has_enhancement(c,"m_wild")
                else match=SMODS.has_enhancement(c,"m_lucky") end
                if match then count=count+times end
            end
        end
        v.bonus="+"..fmt(count*(a.chips or a.mult or 0))
        local xm=a.x_mult or 1.5
        if random then
            v.rolls=localize("lovely_lucky_checks").." "..count
            v.factor="X"..fmt(xm)
        else
            v.factor="X"..fmt(i==4 and xm^count or wild and (a.x_mult or 1.2)^mirrors or 1+(a.hits or 0)*(a.x_per_hit or 0.1))
        end
    end}
end
for i,name in ipairs({"hatenna","hattrem","hatterene","gmax_hatterene"}) do dict["@j_lovely_"..name]=display(true,i) end
for i,name in ipairs({"impidimp","morgrem","grimmsnarl","gmax_grimmsnarl"}) do dict["@j_lovely_"..name]=display(false,i) end
return {dict=dict}
