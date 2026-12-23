-- Optional quest integrations. Preserve the other mods' conditions, counters and rewards.
local bosses = {
    bl_maelmc_rock_giant = {cry="regirock", original="沙漠遗迹打开了", warning="沙漠遗迹的石门轰然洞开，碎岩正聚成人形", entry="纵化碎砾，亦可重铸吾身"},
    bl_maelmc_ice_giant = {cry="regice", original="岛屿洞穴打开了", warning="岛屿洞穴的冰封裂开了，寒气自远古涌来", entry="千年以前的寒冬，至今未曾消融"},
    bl_maelmc_ramping_giant = {cry="regigigas", original="岛屿洞穴伴随着强大的对手打开了", warning="岛屿洞穴深处，传来拖曳大陆的沉重脚步", entry="昔日牵动大陆的双臂，再度舒展"},
    bl_maelmc_steel_giant = {cry="registeel", original="古代坟墓打开了", warning="古代坟墓的石门升起，墓中响起金铁之声", entry="地底万载的重压，铸就这副身躯"},
    bl_maelmc_draconic_giant = {cry="regidrago", original="分裂遗迹伴随着龙系对手打开了", warning="分裂遗迹中，沉睡的龙颚缓缓张开", entry="龙威尽聚于此，一息足以荡平山野"},
    bl_maelmc_electric_giant = {cry="regieleki", original="分裂遗迹伴随着电系对手打开了", warning="分裂遗迹中，雷光已从封环间迸出", entry="封环尚在，雷霆已无处可缚"},
    bl_maelmc_bloodmoon_beast = {cry="ursaluna_bloodmoon", original="野兽在等待……", warning="永久森林深处，一轮血月睁开了眼", entry="月色染红树梢，兽影自雾中直立"},
    bl_maelmc_sepia = {cry="meloetta", original="", warning="", entry="古老之歌再起，尘封的往日随之起舞"},
    bl_maelmc_hearthflame_mask = {cry="ogerpon", original="鬼在等待……", warning="四面俱归，北上乡的鬼，正在山上等你", entry="火灶面具燃起怒焰，照亮了鬼的泪痕"},
    bl_maelmc_wellspring_mask = {cry="ogerpon", original="", warning="", entry="水井面具下，泪水已汇成激流"},
    bl_maelmc_cornerstone_mask = {cry="ogerpon", original="", warning="", entry="础石面具迎风而立，再不退让半步"},
    bl_maelmc_teal_mask = {cry="ogerpon", original="", warning="", entry="碧草面具轻轻一偏，你愿意留下吗？"},
    bl_sonfive_heatran_boss = {cry="heatran", original="快跑！这火山是活的", warning="快退！熔岩之下，有什么活物正沿岩壁爬来！", entry="熔岩山的心跳，就在你脚下"},
    bl_sonfive_darkrai_boss = {cry="darkrai", original="内心深处的梦魇迫近了", warning="新月隐去，心底的梦魇正一步步逼近", entry="你明明醒着，为何还走不出这场梦？"},
    bl_sonfive_meltan_boss = {cry="meltan", original="没想到会这么小！", warning="钢铁堆里探出一颗小脑袋，竟只有螺帽那么大！", entry="螺帽里的独眼，盯上了你手中的钢铁"},
}
local notices = {
    ["听起来远处的门打开了"] = "大地轻颤，远处，古老的石门缓缓开启……",
    ["顽石力量不容小觑"] = "顽石岿然不动，莫小觑它的力量",
    ["你的力量足以摧毁顽石"] = "你的力量，已足以击碎这块顽石",
    ["看来你找到了远古巨人遗迹的钥石"] = "寒意透过掌心，你握着远古巨人的钥石",
    ["或许你并没有受到两位巨人的青睐"] = "龙与雷皆归沉寂，两位巨人都未回应",
    ["已找回水井面具"] = "水井面具归来，泪痕犹在",
    ["已找回火灶面具"] = "火灶面具归来，余烬未熄",
    ["已找回础石面具"] = "础石面具归来，坚心未改",
    ["已找回碧草面具"] = "碧草面具归来，旧日的笑颜依稀可见",
    ["熔岩山深处传来了动静"] = "熔岩山深处，传来金属刮过岩壁的声响……",
    ["火山淬炼出一件又一件"] = "一件又一件珍物，在地火中淬炼成形……",
    ["看样子我螺丝收集的差不多了"] = "螺丝快攒够了，怎么有一颗在动？",
    ["或许能见到钢铁的巨物？"] = "金属相撞，声如雷鸣，莫非来了个大家伙？",
}
local panel = {
    ["遇到某位传奇摄影师"] = "寻访那位拍下传说的摄影师",
    ["沙俪已加入了团队！"] = "沙俪已同行，镜头正待一曲古谣",
    ["与Boos盲注嘴巴战斗"] = "迎战「嘴巴」Boss 盲注",
    ["与血盆大口战斗"] = "寻那张吞尽万籁的血盆大口",
    ["与沙俪共舞！"] = "与沙俪共舞！",
    ["伴随古老之歌 翩翩起舞"] = "古老之歌余韵未歇，你仍踏着舞步",
    ["沙俪在这里！"] = "沙俪已在林间架好相机",
    ["有人想寻求你的帮助"] = "林间有人正等你相助",
    ["完成她的请求"] = "助她拍下所寻的身影",
    ["血月下的熊其实也很温顺"] = "血月褪去，镜头里的巨熊竟如此温顺",
    ["收集水、火、草、岩的强化牌？"] = "水、火、草、岩，四副面具藏于强化牌中",
    ["厄诡椪终于找到了她的伙伴！"] = "这一次，厄诡椪有了并肩回家的人",
    ["其始：挖洞、冲浪会找到前路"] = "其始：挖洞入地，冲浪渡水，前路自现",
    ["你已获得了小螺丝"] = "那颗会动的「小螺丝」，跟着你回来了",
    ["你已克服了内心的梦魇"] = "长夜已尽，你走出了心底的梦魇",
    ["你已征服了火山！"] = "熔岩渐冷，火山之巅已在你脚下",
}
local registered, warnings = {}, {}
for _, boss in pairs(bosses) do
    if not registered[boss.cry] then
        SMODS.Sound {key="cry_"..boss.cry, path="cry_"..boss.cry..".ogg", pitch=1, volume=0.85}
        registered[boss.cry] = true
    end
    if boss.original ~= "" then
        warnings[boss.original] = boss
        panel[boss.original] = boss.warning
    end
end

local function chinese()
    return G.SETTINGS and (G.SETTINGS.language == "zh_CN" or G.SETTINGS.real_language == "zh_CN")
end

local last_game, last_cry, last_time
local function cry(name)
    if lovely_config and lovely_config.quest_cries == false then return end
    local now = G.TIMERS.REAL
    if last_game == G.GAME and last_cry == name and now - last_time < 4 then return end
    last_game, last_cry, last_time = G.GAME, name, now
    play_sound("lovely_cry_"..name, 1, 0.85)
end

local function adapt_notice(args)
    local boss = warnings[args.text]
    if boss then
        args.text = boss.warning
        cry(boss.cry)
    elseif notices[args.text] then
        args.text = notices[args.text]
    end
end

local function rewrite(line)
    if type(line) ~= "string" then return line end
    if panel[line] then return panel[line] end
    if panel[line:gsub("%s+$", "")] then return panel[(line:gsub("%s+$", ""))] end
    -- Inserted progress values must survive translation.
    line = line:gsub("足够多的【力量】", "积蓄【力量】"):gsub("，能够【摧毁】", "，方可【摧毁】")
    line = line:gsub("即为上策，按“冰”", "，按“冰”"):gsub("不动更是妙手", "不动，另有玄机")
    line = line:gsub("光怪陆离，原来还有这么多版本！", "集万般版本于一炉")
    line = line:gsub("不可兼得，请务必保持牌组清明", "不可兼得，牌组须心无旁骛")
    line = line:gsub("^钢铁道具：","金属膜："):gsub("^钢铁塔罗：","战车塔罗：")
    return line
end

local targets = {giants_quest_name=true, kitikami_ogre_quest_name=true,
    sepia_quest_name=true, bloodmoon_beast_quest_name=true,
    quest_heatran=true, quest_darkrai=true, quest_meltan=true}
local wrapped = setmetatable({}, {__mode="k"})
-- The woods checklist uses center keys, while the camera checks names.
local woods = {
    "rowlet","dartrix","decidueye","rookidee","corvisquire","corviknight",
    "pawmi","pawmo","pawmot","flabebe","floette","florges","morpeko"
}
local synced, synced_keys
local function sync_woods()
    local names, keys = timeless_woods_available, timeless_woods_keys
    if not (names and keys and G.P_CENTERS and G.P_CENTERS.j_maelmc_photographer) then return end
    if synced == G.P_CENTERS and synced_keys == keys then return end
    local seen = {}
    for _,k in ipairs(keys) do seen[k]=true end
    for _,name in ipairs(woods) do
        local key = "j_lovely_"..name
        local c = G.P_CENTERS[key]
        if c and c.name and not c.no_collection then
            names[c.name] = true
            if not seen[key] then keys[#keys+1] = key end
        end
    end
    synced, synced_keys = G.P_CENTERS, keys
end

local scanned = setmetatable({}, {__mode="k"})
local function check_perrin(notify)
    sync_woods()
    local run = G.GAME
    if not (run and G.jokers and G.jokers.cards and timeless_woods_available
        and maelmc_photographer_util and G.STAGES and G.STAGE == G.STAGES.RUN) then return end
    if MP and MP.LOBBY and MP.LOBBY.code then return end
    local blind = run.blind
    for _,p in ipairs(G.jokers.cards) do
        if p.config.center_key == "j_maelmc_photographer" and not p.debuff
            and p.ability and p.ability.extra and p.ability.extra.found then
            if not scanned[p] then
                scanned[p] = true
                if not run.bloodmoon_beast_quest_completed then
                    for _,v in ipairs(G.jokers.cards) do
                        if v.config.center and timeless_woods_available[v.config.center.name]
                            and not p.ability.extra.found[v.config.center_key] then
                            maelmc_photographer_util(v)
                        end
                    end
                end
            end
            if chinese() and blind and blind.name == "The Mouth" and not run.sepia_quest_complete
                and G.STATE == G.STATES.SELECTING_HAND and run.current_round
                and run.current_round.lovely_dance_hint ~= (run.round or 0) then
                run.current_round.lovely_dance_hint = run.round or 0
                notify("与沙俪共舞！")
            end
            break
        end
    end
end

local joins = {
    bl_maelmc_rock_giant={"j_maelmc_regirock","顽石为你让路，雷吉洛克愿与你同行"},
    bl_maelmc_ice_giant={"j_maelmc_regice","千年寒冰映出你的身影，雷吉艾斯认可了你"},
    bl_maelmc_steel_giant={"j_maelmc_registeel","金铁之声渐息，雷吉斯奇鲁向你俯首"},
    bl_maelmc_ramping_giant={"j_agar_regigigas","曾拖动大陆的巨人，如今与你并肩而行"},
    bl_maelmc_electric_giant={"j_maelmc_regieleki","雷霆跃入掌心，雷吉艾勒奇选择了你"},
    bl_maelmc_draconic_giant={"j_maelmc_regidrago","龙颚缓缓合拢，雷吉铎拉戈认可了你的力量"},
    bl_maelmc_sepia={"j_maelmc_meloetta","古老之歌有了新的和声，美洛耶塔愿与你共舞"},
    bl_maelmc_bloodmoon_beast={"j_maelmc_bloodmoon_ursaluna",panel["血月下的熊其实也很温顺"]},
    bl_maelmc_teal_mask={"j_maelmc_ogerpon",panel["厄诡椪终于找到了她的伙伴！"]},
    bl_sonfive_heatran_boss={"j_sonfive_heatran",panel["你已征服了火山！"]},
    bl_sonfive_darkrai_boss={"j_sonfive_darkrai",panel["你已克服了内心的梦魇"]},
    bl_sonfive_meltan_boss={"j_sonfive_meltan",panel["你已获得了小螺丝"]},
}

local losses = {
    bl_lovely_distorted_world={"你走了，","倒影得留下"},
    bl_lovely_tree_of_life={"待新芽抽枝，","再来见我吧"},
    bl_lovely_cocoon_of_destruction={"听，","万物归寂了"},
    bl_lovely_end_land={"我的大地，","岂容你撼动"},
    bl_lovely_primal_sea={"潮声已至，","退路已无"},
    bl_maelmc_rock_giant={"碎石千遍，","吾身不灭"},
    bl_maelmc_ice_giant={"这一步，","便是千年"},
    bl_maelmc_steel_giant={"万载锤炼，","岂会留痕"},
    bl_maelmc_ramping_giant={"我才刚刚","迈出第一步"},
    bl_maelmc_electric_giant={"太慢了！","雷声都到了"},
    bl_maelmc_draconic_giant={"这不过是","一声低吟"},
    bl_maelmc_sepia={"别急着走，","再舞一曲？"},
    bl_maelmc_bloodmoon_beast={"镜头里，","只剩月亮了"},
    bl_maelmc_hearthflame_mask={"别靠近，","火还没熄呢"},
    bl_maelmc_wellspring_mask={"我才没哭，","是下雨了"},
    bl_maelmc_cornerstone_mask={"这一次，","我不会退让"},
    bl_maelmc_teal_mask={"你也要","丢下我吗？"},
    bl_sonfive_heatran_boss={"你脚下的山，","还醒着呢"},
    bl_sonfive_darkrai_boss={"醒了？","再看看窗外"},
    bl_sonfive_meltan_boss={"咦？","你在找我吗"},
}

-- Keep the native blind sprite, name and shaders in the loss panel.
local score_row = create_UIBox_round_scores_row
if score_row then
    function create_UIBox_round_scores_row(score, ...)
        local row = score_row(score, ...)
        if score ~= "defeated_by" or G.STATE ~= G.STATES.GAME_OVER or not chinese() then return row end
        local blind = G.GAME.blind
        local obj = blind and blind.config and blind.config.blind
        local lines = obj and losses[obj.key]
        if not lines then return row end
        local icon = row
        for _,index in ipairs({2,1,1,2}) do
            icon = icon and icon.nodes and icon.nodes[index]
        end
        if not (icon and icon.nodes and #icon.nodes == 1 and icon.nodes[1].n == G.UIT.O) then return row end
        icon.config.padding = 0
        local bubble = {n=G.UIT.C, config={id="lovely_loss_line",align="cm",
            colour=G.C.WHITE, r=0.13, padding=0.07, minw=1.85}, nodes={}}
        for _,text in ipairs(lines) do
            table.insert(bubble.nodes, {n=G.UIT.R, config={align="cm"}, nodes={
                {n=G.UIT.O, config={object=DynaText({string={text}, colours={G.C.UI.TEXT_DARK},
                    scale=0.34, maxw=1.85})}}
            }})
        end
        for i=1,3 do
            table.insert(icon.nodes,{n=G.UIT.B, config={w=0.055,h=0.09*i,colour=G.C.WHITE}})
        end
        table.insert(icon.nodes,bubble)
        return row
    end
end

local function watch_rewards(notify)
    local defeat = Blind.defeat
    function Blind:defeat(...)
        local run = G.GAME
        local obj = self.config and self.config.blind
        local reward = obj and joins[obj.key]
        if not (reward and chinese() and run and self == run.blind and G.jokers and G.E_MANAGER) then
            return defeat(self,...)
        end
        local before = {}
        for _,c in ipairs(G.jokers.cards) do before[c]=true end
        local result = defeat(self,...)
        -- Run after the boss's queued award, including Sonfive's delayed grant.
        G.E_MANAGER:add_event(Event({blocking=false, func=function()
            if G.GAME == run and G.jokers then
                for _,c in ipairs(G.jokers.cards) do
                    if not before[c] and c.config.center_key == reward[1] then
                        notify(reward[2])
                        break
                    end
                end
            end
            return true
        end}))
        return result
    end
end

local function adapt_book()
    for _, quest in ipairs(MAELMC_QUESTS or {}) do
        local original = quest.display_text
        if targets[quest.name] and type(original)=="function" and not wrapped[original] then
            quest.display_text = function(...)
                local lines = original(...)
                if not chinese() or type(lines)~="table" then return lines end
                local result = {}
                for k,line in pairs(lines) do result[k] = rewrite(line) end
                return result
            end
            wrapped[quest.display_text] = true
        end
    end
end

return function(queue_notice)
    local set = Blind.set_blind
    function Blind:set_blind(blind, reset, silent, ...)
        local result = set(self, blind, reset, silent, ...)
        local boss = blind and bosses[blind.key]
        if boss and not reset and not silent and G.GAME and self == G.GAME.blind and G.E_MANAGER then
            G.E_MANAGER:add_event(Event({trigger="after", delay=0.5, blocking=false, blockable=false,
                func=function()
                    if G.GAME and self == G.GAME.blind and self.config.blind == blind then
                        if chinese() then queue_notice(boss.entry) end
                        if boss.original == "" then cry(boss.cry) end
                    end
                    return true
                end}))
        end
        return result
    end
    watch_rewards(queue_notice)
    return adapt_notice, function()
        check_perrin(queue_notice)
        adapt_book()
    end
end
