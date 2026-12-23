-- Optional integration: Gem owns Milcery, all six Sweets and the temporary forms.
if not (SMODS.Mods.GemPokermon and SMODS.Mods.GemPokermon.can_load ~= false) then
  return {enabled=false}
end
local base, pop = "j_Gem_alcremie", "j_lovely_alcremiepop"
local flavors = {"berry","love","star","clover","flower","ribbon"}
local function sweet_name(i) return localize("lovely_pop_"..flavors[i]) end
local field = "lovely_sweet_ids"
local function ids(card)
  return card and card.ability and type(card.ability.extra)=="table" and card.ability.extra[field] or ""
end
local function has(s,i) return s:find(tostring(i),1,true) ~= nil end
local function sweet(i) return "c_Gem_"..flavors[i].."sweet" end
local function keep(c)
  local keys=c.poke_custom_values_to_keep or {}
  for _,k in ipairs(keys) do if k==field then return end end
  keys[#keys+1]=field
  c.poke_custom_values_to_keep=keys
end
local function coll_name()
  local d = G.localization and G.localization.descriptions and G.localization.descriptions.Other
  local e = d and d.lovely_pop_collection
  return (e and e.name) or "糖饰收集"
end

local function prog_name()
  local d = G.localization and G.localization.descriptions and G.localization.descriptions.Other
  local e = d and d.lovely_sweet_progress
  return (e and e.name) or "奶仙啵啵"
end

local function write_desc(key, name, lines)
  if not (G.localization and G.localization.descriptions) then return end
  G.localization.descriptions.Other = G.localization.descriptions.Other or {}
  local parsed = {}
  for i = 1, #lines do parsed[i] = loc_parse_string(lines[i]) end
  G.localization.descriptions.Other[key] = { name = name, text = lines, text_parsed = parsed }
end

local function set_collection(s)
  local a, b = {}, {}
  for i = 1, #flavors do
    if has(s, i) then
      local row = #a < 3 and a or b
      row[#row + 1] = sweet_name(i)
    end
  end
  if #a == 0 and #b == 0 then return end
  local lines = { "已收集{C:attention}" .. #s .. "/6{}种" }
  if #a > 0 then lines[#lines + 1] = table.concat(a, " ") end
  if #b > 0 then lines[#lines + 1] = table.concat(b, " ") end
  write_desc("lovely_pop_collection", coll_name(), lines)
end

local function set_progress(s)
  local labels = {}
  for i = 1, #flavors do
    if has(s, i) then labels[#labels + 1] = sweet_name(i) end
  end
  if #labels == 0 then return end
  local lines = {
    "使用{C:attention}3种不同糖饰{}后",
    "在糖饰形态恢复时进化",
    "{C:inactive}已收集 " .. #s .. "/3 · " .. table.concat(labels, " ") .. "{}",
  }
  write_desc("lovely_sweet_progress", prog_name(), lines)
end

local function target(i)
  return pokermon.find_leftmost_or_highlighted(function(j)
    local k=j.config.center.key
    return not j.debuff and (k==base or (k==pop and not has(ids(j),i)))
  end)
end
local function patch_flavor(i)
  local form,item=G.P_CENTERS[base.."_"..flavors[i]],G.P_CENTERS[sweet(i)]
  if not (form and item) or item.lovely_pop_hook then return end
  item.lovely_pop_hook=true
  keep(form)
  local calc, use, can=form.calculate,item.use,item.can_use
  form.calculate=function(self,card,ctx)
    if ctx.evolution and #ids(card)>=3 then
      return pokermon.level_evo(self,card,ctx,pop)
    end
    return calc(self,card,ctx)
  end
  item.can_use=function(self,card,...)
    local j=target(i)
    if j and j.config.center.key==pop then return true end
    return can(self,card,...)
  end
  item.use=function(self,card,...)
    local j=target(i)
    if not j then return end
    local s=ids(j)
    if not has(s,i) then
      s=s..i
      j.ability.extra[field]=s
      SMODS.calculate_effect({message=sweet_name(i).." "..#s..(j.config.center.key==pop and "/6" or "/3"),colour=G.C.PURPLE},j)
    end
    if j.config.center.key==pop then
      pokermon.set_spoon_item(card)
      return
    end
    return use(self,card,...)
  end
end
local function patch()
  local c=G.P_CENTERS[base]
  if not (c and G.P_CENTERS[pop]) then return end
  keep(c)
  if not c.lovely_pop_progress then
    c.lovely_pop_progress=true
    local old=c.loc_vars
    c.loc_vars=function(self,q,card)
      local result=old(self,q,card)
      if q then
        local s=ids(card)
        if #s>0 then
          set_progress(s)
          q[#q+1]={set="Other",key="lovely_sweet_progress"}
        end
      end
      return result
    end
  end
  for i=1,6 do patch_flavor(i) end
end

local start=Game.start_run
function Game:start_run(...)
  patch()
  return start(self,...)
end

local function shop(card,s)
  local choices={}
  for i=1,6 do
    local key=sweet(i)
    if not has(s,i) and G.P_CENTERS[key] and not pokermon.find_card(key) then
      choices[#choices+1]=key
    end
  end
  if #choices==0 or not SMODS.pseudorandom_probability(card,"lovely_pop_shop",1,4) then return end
  local item=SMODS.create_card{area=G.shop_jokers,key=pseudorandom_element(choices,pseudoseed("lovely_pop_pick"))}
  if G.GAME.shop.joker_max==1 then
    G.shop_jokers.config.card_limit=2
    G.shop_jokers.T.w=2.04*G.CARD_W
    G.shop:recalculate()
  end
  G.shop_jokers:emplace(item)
  item.cost=0
  create_shop_card_ui(item)
  item:juice_up()
end
local function room()
  return #G.consumeables.cards+(G.GAME.consumeable_buffer or 0)<G.consumeables.config.card_limit
end
local function reward(i)
  if not room() then return end
  if i==2 then
    for _,j in ipairs(G.jokers.cards) do
      if j.config.center.stage then
        local key=pokermon.energy.get_matching_energy(j)
        if key then SMODS.add_card{set="poke_energy",key=key} end
        return
      end
    end
  elseif i==5 then SMODS.add_card{set="poke_item"}
  elseif i==6 then SMODS.add_card{set="Tarot"} end
end
local joker={
  name="alcremiepop",atlas="jokers",pos={x=6,y=0},poke_no_custom_atlas=true,
  rarity="poke_safari",cost=12,stage="Two",ptype="Fairy",gen=8,designer="Licaiwei",artist="Licaiwei",
  blueprint_compat=false,perishable_compat=true,eternal_compat=true,
  custom_pool_func=true,in_pool=function() return false end,
  config={extra={money=6,lovely_sweet_ids=""}},
  loc_vars=function(self,q,card)
    local s=ids(card)
    local x,y=SMODS.get_probability_vars(card,1,4,"lovely_pop_shop")
    if q and #s>0 then
      set_collection(s)
      q[#q+1]={set="Other",key="lovely_pop_collection"}
    end
    return {vars={card.ability.extra.money,x,y}}
  end,
  calc_dollar_bonus=function(self,card)
    return pokermon.ease_poke_dollars(card,"alcremiepop",card.ability.extra.money,true)
  end,
  calculate=function(self,card,ctx)
    if ctx.blueprint or ctx.retrigger_joker then return end
    local s=ids(card)
    local times=#s==6 and 2 or 1
    if ctx.reroll_shop and G.shop_jokers then shop(card,s)
    elseif ctx.setting_blind and has(s,2) then
      for n=1,times do reward(2) end
    elseif ctx.before and ctx.cardarea==G.jokers then
      if has(s,3) then ease_dollars(2*times) end
      if G.GAME.current_round.hands_played==0 then
        if has(s,1) and ctx.scoring_name then level_up_hand(card,ctx.scoring_name,true,times) end
        for n=1,times do
          if has(s,5) then reward(5) end
          if has(s,6) then reward(6) end
        end
      end
    elseif ctx.individual and ctx.cardarea==G.play and has(s,4) then
      local amount=0
      for n=1,times do
        if SMODS.pseudorandom_probability(card,"lovely_pop_clover",1,5) then amount=amount+2 end
      end
      if amount>0 then return {dollars=amount} end
    end
  end
}
return {name="AlcremiePop",enabled=true,list={joker}}

