local forms = {"vaporeon","jolteon","flareon","espeon","umbreon","leafeon","glaceon","sylveon"}
local function center(i) return G.P_CENTERS["j_poke_"..forms[i]] end
local function exclusive() return false end
local function cash_mult()
    return 4 * math.max(0, math.floor((G.GAME.dollars or 0)/10))
end
local EEVEE_NAMES={{name="水伊布",key="lovely_eevee_vaporeon",hex="4FA8E0"},{name="雷伊布",key="lovely_eevee_jolteon",hex="F2D22E"},{name="火伊布",key="lovely_eevee_flareon",hex="F28C3A"},{name="太阳伊布",key="lovely_eevee_espeon",hex="C77DE0"},{name="月亮伊布",key="lovely_eevee_umbreon",hex="A8A8BC"},{name="叶伊布",key="lovely_eevee_leafeon",hex="9BCB6B"},{name="冰伊布",key="lovely_eevee_glaceon",hex="7FD8E8"},{name="仙子伊布",key="lovely_eevee_sylveon",hex="F2A0C4"}}
local function ensure_eevee_colours()
    if not (G and G.ARGS and G.ARGS.LOC_COLOURS) then return end
    for _,v in ipairs(EEVEE_NAMES) do
        if not G.ARGS.LOC_COLOURS[v.key] then G.ARGS.LOC_COLOURS[v.key]=HEX(v.hex) end
    end
end
local function colour_eevee_line(i,line)
    local v=EEVEE_NAMES[i]
    if v and line:sub(1,#v.name)==v.name then
        ensure_eevee_colours()
        return "{C:"..v.key.."}"..v.name.."{}"..line:sub(#v.name+1)
    end
    return line
end
local function per_evo(card)
    local e=card and card.ability and card.ability.extra
    return type(e)=="table" and type(e.per_evo)=="number" and e.per_evo or 5
end
-- Display and scoring need eligibility only. get_highest_evo rolls a
-- random branch even when called from a tooltip or JokerDisplay.
local function can_evolve(j)
    local c=j.config and j.config.center
    local stage=c and POKE_STAGES[c.stage]
    if not stage then return false end
    local name=j.name or (j.ability and j.ability.name) or c.name
    if not name then return false end
    local override=pokermon.get_evo_overrides(name).highest_evo
    if override then return type(override)~="table" or #override>0 end
    if not stage.next then return false end
    local prefix="j_"..(c.poke_custom_prefix or "poke").."_"
    local last,count=nil,0
    for _,entry in ipairs(pokermon.get_family_list(name) or {}) do
        local key=type(entry)=="table" and entry.key or entry
        local member=G.P_CENTERS[prefix..key]
        local info=member and POKE_STAGES[member.stage]
        if info then
            count=count+1
            if info.prev and not member.aux_poke then last=member end
        end
    end
    if count<2 or not last then return false end
    if last.stage=="Legendary" then return true end
    if last.stage==c.stage then return false end
    return stage.next~=last.stage or
        pokermon.get_previous_evo_from_center(last,true)==(j.config.center_key or c.key)
end
local function team_mult(card)
    local n=0
    local per=per_evo(card)
    for _,j in ipairs(G.jokers and G.jokers.cards or {}) do
        if can_evolve(j) then n=n+per end
    end
    return n
end
local pikachu = {
    partner_cash=cash_mult, name="partner_pikachu", designer="Licaiwei", atlas="partners", pos={x=0,y=0}, poke_no_custom_atlas=true, ptype="Lightning",
    stage="Basic", gen=1, rarity="lovely_bond", cost=10, in_pool=exclusive,
    eternal_compat=true, perishable_compat=false, blueprint_compat=true,
    config={extra={spent=0, boosts=0}},
    loc_vars=function(self,queue,card)
        local e=card.ability.extra
        return {vars={cash_mult(),1+e.boosts/10,e.spent}}
    end,
    calculate=function(self,card,c)
        local e=card.ability.extra
        if c.setting_blind then return {dollars=4} end
        if c.money_altered and c.from_shop and (c.amount or 0)<0 and not c.blueprint and not c.retrigger_joker then
            local total=e.spent-c.amount
            local steps=math.floor(total/20)
            e.spent=total-steps*20
            if steps>0 then
                e.boosts=e.boosts+steps
                return {message=localize{type="variable",key="a_xmult",vars={1+e.boosts/10}},colour=G.C.MULT}
            end
        elseif c.joker_main then
            local m=cash_mult()
            return {mult=m>0 and m or nil,x_mult=e.boosts>0 and 1+e.boosts/10 or nil}
        end
    end,
}

-- Each digit records one learned move, in acquisition order.
local function has(e,i) return e.moves:find(tostring(i),1,true)~=nil end
local function passive(e)
    if #e.moves==8 then return 2,0,0 end
    return has(e,4) and 3 or 0,has(e,5) and 1 or 0,has(e,8) and 1 or 0
end
local function adjust(s,h,b)
    if s~=0 then G.GAME.poke_scry_amount=math.max(0,(G.GAME.poke_scry_amount or 0)+s) end
    if h~=0 then G.hand:change_size(h) end
    if b~=0 then G.consumeables.config.card_limit=G.consumeables.config.card_limit+b end
end
local function learn(card,e)
    local pool={}
    for i=1,8 do if not has(e,i) then pool[#pool+1]=i end end
    local i=pseudorandom_element(pool,pseudoseed("lovely_partner_eevee"))
    local s,h,b=passive(e)
    e.moves=e.moves..i
    if #e.moves==8 then
        for id,field in ipairs({"chip_mod","money","Xmult_multi","Xmult","hand_played","none","retriggers"}) do
            local form=center(id)
            if form and form.config.extra and form.config.extra[field] then e[field]=form.config.extra[field] end
        end
        local moon=center(5)
        if moon and moon.set_ability then moon:set_ability(card,true) end
    end
    local ns,nh,nb=passive(e)
    adjust(ns-s,nh-h,nb-b)
    return {message=localize("lovely_partner_move_"..i).."！",colour=G.C.ATTENTION}
end

-- Dispatch only contexts used by the original eight centers. Keep their own
-- ability parameters on this card, including Umbreon's changing poker hand.
local function original(i,card,c)
    local form=center(i)
    if form and form.calculate then return form:calculate(card,c) end
end
local function full(card,c)
    if c.first_hand_drawn then
        original(5,card,c)
        return original(8,card,c)
    elseif c.discard then
        local result=original(2,card,c)
        local moon=original(5,card,c)
        if moon then
            result=result or {}
            for k,v in pairs(moon) do result[k]=v end
        end
        return result
    elseif c.after then return original(5,card,c)
    elseif c.mod_probability then return original(6,card,c)
    elseif c.repetition then return original(7,card,c)
    elseif c.individual and c.cardarea==G.play and c.scoring_hand then
        original(1,card,c)
        return original(3,card,c)
    elseif c.joker_main then
        local result=original(4,card,c) or {}
        result.mult=team_mult(card)
        return result
    end
end
local eevee = {
    partner_team=team_mult, name="partner_eevee", designer="Licaiwei", atlas="partners", pos={x=1,y=0}, poke_no_custom_atlas=true, ptype="Colorless",
    stage="Basic", gen=1, rarity="lovely_bond", cost=10, in_pool=exclusive,
    eternal_compat=true, perishable_compat=false, blueprint_compat=true,
    config={extra={moves="",hand_played="High Card",per_evo=5}},
    add_to_deck=function(self,card) adjust(passive(card.ability.extra)) end,
    remove_from_deck=function(self,card)
        local s,h,b=passive(card.ability.extra)
        adjust(-s,-h,-b)
    end,
    loc_vars=function(self,queue,card)
        local e=card.ability.extra
        if #e.moves==8 then
            queue[#queue+1]={set="Other",key="lovely_partner_all",vars={
                localize(G.GAME.current_round.espeon_suit or "Spades","suits_singular"),
                localize(e.hand_played,"poker_hands")}}
        else
            if #e.moves>0 then
                local key="lovely_partner_moves_"..e.moves
                local desc=G.localization.descriptions.Other
                if not desc[key] then
                    local base=desc.lovely_partner_moves
                    local lines={}
                    local parsed={}
                    for i=1,8 do
                        if has(e,i) and base.text[i] then
                            local line=(base.text[i]:gsub("^%s*{C:attention}#%d+#{}%s*",""))
                            line=colour_eevee_line(i,line)
                            lines[#lines+1]=line
                            parsed[#parsed+1]=loc_parse_string(line)
                        end
                    end
                    local title=(base.name:gsub("（.-）$",""))
                    desc[key]={name=title,text=lines,text_parsed=parsed,name_parsed={loc_parse_string(title)}}
                end
                queue[#queue+1]={set="Other",key=key,vars={}}
            end
        end
        if #e.moves==8 then return {vars={team_mult(card),per_evo(card)},key="j_lovely_partner_eevee_all"} end
        return {vars={team_mult(card),#e.moves,per_evo(card)}}
    end,
    calc_dollar_bonus=function(self,card)
        local e=card.ability.extra
        if #e.moves<8 and has(e,2) then return 5 end
    end,
    calculate=function(self,card,c)
        local e=card.ability.extra
        if #e.moves==8 then return full(card,c) end
        if c.end_of_round and c.main_eval and c.beat_boss and not c.game_over and not c.blueprint and not c.retrigger_joker then
            return learn(card,e)
        elseif c.joker_main then
            return {mult=team_mult(card)+(has(e,3) and 15 or 0),chips=has(e,1) and 100 or nil}
        elseif c.mod_probability and not c.blueprint and has(e,6) then
            return {numerator=c.numerator+1}
        elseif c.repetition and c.cardarea==G.play and not c.end_of_round and has(e,7) then
            for _,v in ipairs(c.scoring_hand or G.play.cards) do
                if not v.debuff and next(SMODS.get_enhancements(v)) then
                    if v==c.other_card then return {message=localize("k_again_ex"),repetitions=1,card=card} end
                    break
                end
            end
        end
    end,
}
return {name="Let's Go",enabled=true,family={},list={pikachu,eevee}}
