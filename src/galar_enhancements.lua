-- Both lines share conversion order, progress tracking and Pokermon's evolution helpers.
return function(wild)
    local names = wild and {"hatenna","hattrem","hatterene","gmax_hatterene"}
        or {"impidimp","morgrem","grimmsnarl","gmax_grimmsnarl"}
    local enhancement = wild and "m_wild" or "m_lucky"
    local gmax = SMODS.Rarities and SMODS.Rarities.agar_gmax
    local reflected = setmetatable({}, {__mode="k"})
    local list = {}
    local function make(i)
        local giant = i == 4
        local e = {}
        if not giant then
            if wild then e.chips = 20*i else e.mult = 3*i end
        end
        if giant then e.x_mult = 1.5 end
        if wild and i == 3 then e.x_mult = 1.2 end
        if not wild and i == 3 then e.x_per_hit = 0.1 end
        if i == 1 then e.rounds = 5 end
        if i == 2 then e.scored = 0 end
        if i == 3 and not wild then e.hits = 0 end
        local j = {
            name=names[i], gen=8, designer="Licaiwei", ptype=wild and "Psychic" or "Dark",
            stage=({"Basic","One","Two","Gigantamax"})[i],
            rarity=({1,2,"poke_safari","agar_gmax"})[i], cost=({4,6,8,12})[i],
            dependencies=i==4 and {"Agarmons"} or nil,
            config={extra=e, evo_rqmt=i==2 and 15 or nil},
            attributes={giant and "xmult" or wild and "chips" or "mult", "enhancements",
                i==1 and "round_evo" or i==2 and "scaling_evo" or "xmult"},
            blueprint_compat=true, eternal_compat=true, perishable_compat=not giant,
            gmax=i==3 and gmax and names[4] or nil,
        }
        if giant then
            j.display_size={w=85.2,h=114}
            j.in_pool=function() return false end
            j.lovely_own_callout=true
        end
        function j:loc_vars(queue, card)
            local a=card.ability.extra
            queue[#queue+1]=G.P_CENTERS[enhancement]
            if i==1 then
                return {vars={a.chips or a.mult or 0, a.rounds or 0}}
            elseif i==2 then
                return {vars={a.chips or a.mult or 0, wild and 1 or 2, a.scored or 0, self.config.evo_rqmt or 15}}
            elseif i==3 then
                if wild then
                    return {vars={a.chips or 0, 2, a.x_mult or 1.2}}
                end
                return {vars={a.mult or 0, a.x_per_hit or 0.1, 1+(a.hits or 0)*(a.x_per_hit or 0.1)}}
            end
            return {vars={a.x_mult or 1.5}}
        end
        return j
    end
    for i=1,(gmax and 4 or 3) do list[i]=make(i) end

    if wild then
        local mod=SMODS.current_mod
        local previous=mod.set_debuff
        function mod.set_debuff(c,...)
            if c.playing_card and (reflected[c] or next(SMODS.find_card("j_lovely_gmax_hatterene"))) then
                return "prevent_debuff"
            end
            if previous then return previous(c,...) end
        end
        local function refresh()
            if SMODS.enh_cache then SMODS.enh_cache:clear() end
            if G.GAME and G.GAME.blind then
                for _,c in ipairs(G.playing_cards or {}) do SMODS.recalc_debuff(c) end
            end
        end
        local function defer_refresh()
            G.E_MANAGER:add_event(Event({func=function() refresh(); return true end}))
        end
        if list[4] then
            list[4].add_to_deck=defer_refresh
            list[4].remove_from_deck=defer_refresh
        end
    end

    local function normal(i)
        local limit=wild and math.max(0,i-1) or (i==1 and 0 or i==2 and 2 or math.huge)
        return function(self,card,ctx)
            local a=card.ability.extra
            local own=not (ctx.blueprint or ctx.retrigger_joker or ctx.repetition)
            if own and ((wild and ctx.before) or (not wild and ctx.pre_discard and not ctx.hook)) then
                local first=(wild and G.GAME.current_round.hands_played or G.GAME.current_round.discards_used)==0
                local converted=0
                for n,c in ipairs((wild and ctx.scoring_hand or not wild and ctx.full_hand) or {}) do
                    local mirror=wild and i==3 and c.debuff
                    if first and converted<limit and c.config.center==G.P_CENTERS.c_base then
                        c:set_ability(G.P_CENTERS[enhancement],nil,true)
                        c:juice_up()
                        converted=converted+1
                    end
                    if wild and i==3 and (mirror or c.debuff) then
                        reflected[c]=true
                        c:set_debuff(false)
                    end
                end
            end
            if wild and i==3 and ctx.after and own then
                for c in pairs(reflected) do
                    reflected[c]=nil
                    if G.GAME and G.GAME.blind then SMODS.recalc_debuff(c) end
                end
            end
            if ctx.individual and ctx.cardarea==G.play and not ctx.end_of_round then
                local c=ctx.other_card
                if c.debuff then return end
                local match=SMODS.has_enhancement(c,enhancement)
                if match and own and i==2 then a.scored=a.scored+1 end
                if wild then
                    local mirror=i==3 and reflected[c]
                    if match or mirror then return {chips=match and a.chips or nil,x_mult=mirror and (a.x_mult or 1.2) or nil} end
                elseif match then
                    if i==3 and own and c.lucky_trigger then a.hits=a.hits+1 end
                    return {mult=a.mult}
                end
            end
            if i==1 then return pokermon.level_evo(self,card,ctx,"j_lovely_"..names[2]) end
            if i==2 then
                return pokermon.scaling_evo(self,card,ctx,"j_lovely_"..names[3],a.scored,self.config.evo_rqmt)
            end
            if not wild then
                if ctx.joker_main and a.hits>0 then return {x_mult=1+a.hits*(a.x_per_hit or 0.1)} end
                if ctx.end_of_round and not ctx.individual and own then a.hits=0 end
            end
        end
    end
    for i=1,3 do list[i].calculate=normal(i) end

    if list[4] then
        list[4].calculate=function(self,card,ctx)
            if ctx.check_enhancement and (not wild or (ctx.other_card and ctx.other_card.playing_card)) then return {[enhancement]=true} end
            if ctx.before and not ctx.blueprint and not ctx.retrigger_joker and next(ctx.scoring_hand or {}) then
                card_eval_status_text(card,"extra",nil,nil,nil,{
                    message=localize("lovely_"..names[4]), colour=G.C.RARITY.agar_gmax or G.C.RED})
            end
            if ctx.individual and ctx.cardarea==G.play and not ctx.end_of_round and not ctx.other_card.debuff
                and (wild or ctx.other_card.lucky_trigger) then return {x_mult=card.ability.extra.x_mult or 1.5} end
        end
    end
    return {name=names[1].." Family",enabled=true,list=list}
end
