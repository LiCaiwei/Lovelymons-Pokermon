-- 默认复用 Pokermon 图集，自有图集在注册卡牌前统一加载。
assert(SMODS.load_file("src/sprites.lua"))()
assert(SMODS.load_file("src/rare_candy.lua"))()

-- 新牌默认使用与 name 相同的贴图；也可写 pokermon_sprite = "其他宝可梦英文名"。
local function lovely_center(k)
    return (SMODS.Centers and SMODS.Centers[k]) or (G.P_CENTERS and G.P_CENTERS[k])
end

local starter_gens = {
    { "关都", { "bulbasaur", "charmander", "squirtle" } },
    { "城都", { "chikorita", "cyndaquil", "totodile" } },
    { "丰缘", { "treecko", "torchic", "mudkip" } },
    { "神奥", { "turtwig", "chimchar", "piplup" } },
    { "合众", { "snivy", "tepig", "oshawott" } },
    { "卡洛斯", { "chespin", "fennekin", "froakie" } },
    { "阿罗拉", { "rowlet", "litten", "popplio" } },
    { "伽勒尔", { "grookey", "scorbunny", "sobble" } },
    { "帕底亚", { "sprigatito", "fuecoco", "quaxly" } },
    { "洗翠", { "cyndaquil", "rowlet", "oshawott" } },
    { "传说 Z-A", { "tepig", "totodile", "chikorita" } },
    { "Let's Go", { "partner_pikachu", "partner_eevee" } },
}
_G.lovely_starter_gens = starter_gens
local starter_names = {}
for _, gen in ipairs(starter_gens) do
    for _, name in ipairs(gen[2]) do starter_names[name] = true end
end

local function register_with_pokermon_sprite(item)
    if starter_names[item.name] then item.starter = true end
    local card_name = item.name
    local sprite_name = item.pokermon_sprite or card_name

    -- 自带图集与坐标的卡不查主 Mod 贴图表，直接按自定义图集注册。
    if item.atlas and item.pos then
        pokermon.Pokemon(item, item.inject_prefix or "lovely", true)
        return
    end

    if not PokemonSprites or not PokemonSprites[sprite_name] then
        error(string.format(
            "[Lovemon] 找不到主 Mod 贴图 '%s'（卡牌 '%s'）。请检查 Pokermon 版本和 pokermon_sprite。",
            tostring(sprite_name), tostring(card_name)
        ))
    end

    -- 主 Mod 按 item.name 查询贴图。临时换成贴图名，注册键仍使用原卡牌名。
    item.name = sprite_name
    pokermon.sprites.load_atlas(item)
    pokermon.sprites.load_sprites(item)
    item.name = card_name

    if not item.atlas or not item.pos then
        error(string.format("[Lovemon] 主 Mod 贴图 '%s' 缺少图集或坐标。", tostring(sprite_name)))
    end

    -- false 表示使用 Pokermon 的图集；它会补上 poke_ 图集前缀并启用对应闪光图集。
    -- inject_prefix = "poke" 时把注册键改成 poke_<name> 并关掉 Mod 前缀，注册进主 Mod 命名空间。
    local prefix = item.inject_prefix
    if prefix then
        local load_pokemon_ref = pokermon.load_pokemon
        pokermon.load_pokemon = function(it)
            it.key = prefix .. '_' .. card_name
            it.prefix_config = it.prefix_config or {}
            it.prefix_config.key = { mod = false }
            return load_pokemon_ref(it)
        end
        pokermon.Pokemon(item, prefix, false)
        pokermon.load_pokemon = load_pokemon_ref
    else
        pokermon.Pokemon(item, "lovely", false)
    end
end

SMODS.Rarity {
    key = "bond",
    default_weight = 0,
    badge_colour = HEX("b26cbb"),
    pools = { ["Joker"] = true },
    get_weight = function(self, weight, object_type)
        return 0
    end,
}

-- 2. 加载宝可梦
local subdir = "src/pokemon/"
local files = NFS.getDirectoryItems(SMODS.current_mod.path .. subdir)
local lovely_families = {}

for _, file in ipairs(files) do
    local file_type = NFS.getInfo(SMODS.current_mod.path .. subdir .. file).type
    if file_type ~= "directory" and file:sub(-4) == ".lua" then
        local poke = assert(SMODS.load_file(subdir .. file))()
        if poke.enabled and poke.list then
            -- poke.family 可以显式声明家族（支持 {key=..., form=...} 的形态条目），
            -- 没写就按 list 里的名字自动拼一条进化链。
            local family = poke.family
            local prefix = poke.list[1] and poke.list[1].inject_prefix or "lovely"
            for _, item in ipairs(poke.list) do
                register_with_pokermon_sprite(item)
            end
            if not family then
                family = {}
                for _, item in ipairs(poke.list) do
                    family[#family + 1] = item.name
                end
            end
            if #family > 1 then
                pokermon.add_family(family)
            end
            local keys = {}
            local seen_keys = {}
            local faces = {}
            local seen_faces = {}
            for _, f in ipairs(family) do
                local fkey = type(f) == "table" and f.key or f
                local k = "j_" .. prefix .. "_" .. fkey
                if not seen_keys[k] then
                    seen_keys[k] = true
                    keys[#keys + 1] = k
                end
                local form = type(f) == "table" and f.form or nil
                local face_key = k
                if type(f) == "table" and f.center then
                    local cand = f.center
                    if type(cand) == "string" then
                        face_key = cand
                    else
                        face_key = cand[1]
                        for _, ck in ipairs(cand) do
                            if G.P_CENTERS[ck] then face_key = ck break end
                        end
                    end
                end
                local fid = face_key .. "#" .. tostring(form or 0)
                if not seen_faces[fid] then
                    seen_faces[fid] = true
                    faces[#faces + 1] = { key = face_key, form = form }
                end
            end
            if #keys == 0 then
                for _, item in ipairs(poke.list) do
                    keys[#keys + 1] = "j_" .. prefix .. "_" .. item.name
                    faces[#faces + 1] = { key = "j_" .. prefix .. "_" .. item.name }
                end
            end
            local config_key = (poke.list[1] and poke.list[1].name)
                or (keys[1] and keys[1]:gsub("^j_" .. prefix .. "_", "")) or nil
            if config_key then
                for _, k in ipairs(keys) do
                    local center = lovely_center(k)
                    if center then center.lovely_config_key = config_key end
                end
                lovely_families[#lovely_families + 1] = { keys = keys, faces = faces, config_key = config_key }
            end
        end
    end
end

SMODS.current_mod.lovely_families = lovely_families

assert(SMODS.load_file("src/mega_links.lua"))()

lovely_config = SMODS.current_mod.config
if lovely_config.costume_pikachu == nil then lovely_config.costume_pikachu = true end
if lovely_config.pikachu_costume == nil then lovely_config.pikachu_costume = true end
if lovely_config.pikachu_hats == nil then lovely_config.pikachu_hats = true end

-- 读档时把已关闭的宝可梦从图鉴里隐藏
for _, fam in ipairs(lovely_families) do
    if lovely_config[fam.config_key] == false then
        for _, k in ipairs(fam.keys) do
            local center = lovely_center(k)
            if center then center.no_collection = true end
        end
    end
end

-- 配置页：卡片总览
assert(SMODS.load_file("src/config_tab.lua"))()

assert(SMODS.load_file("src/pikachu_costumes.lua"))()

assert(SMODS.load_file("src/gmax_callouts.lua"))()

assert(SMODS.load_file("src/seal_fix.lua"))()

assert(SMODS.load_file("src/deck_sleeve.lua"))()

assert(SMODS.load_file("src/uber_starter_compat.lua"))()

assert(SMODS.load_file("src/energy_values.lua"))()
assert(SMODS.load_file("src/primal_orb.lua"))()
assert(SMODS.load_file("src/gmax_state.lua"))()
assert(SMODS.load_file("src/quests.lua"))()
assert(SMODS.load_file("src/decks.lua"))()
SMODS.current_mod.lovely_prepare_pages()

if _G.lovely_starter_gens then
    for _, gen in ipairs(_G.lovely_starter_gens) do
        for _, name in ipairs(gen[2]) do
            for _, prefix in ipairs({ "j_lovely_", "j_poke_" }) do
                local center = lovely_center(prefix .. name)
                if center then
                    center.starter = true
                    if type(center.attributes) == "table" then
                        local has = false
                        for _, attr in ipairs(center.attributes) do
                            if attr == "starter" then has = true break end
                        end
                        if not has then center.attributes[#center.attributes + 1] = "starter" end
                    end
                end
            end
        end
    end
end

-- 3. 加载 JokerDisplay 兼容
if (SMODS.Mods["JokerDisplay"] or {}).can_load then
    local jd_dir = "src/jokerdisplay/"
    local jd_files = NFS.getDirectoryItems(SMODS.current_mod.path .. jd_dir)

    for _, file in ipairs(jd_files) do
        local file_type = NFS.getInfo(SMODS.current_mod.path .. jd_dir .. file).type
        if file_type ~= "directory" then
            local defs = assert(SMODS.load_file(jd_dir .. file))()
            if defs.dict then
                for key, item in pairs(defs.dict) do
                    if key:sub(1, 1) == "@" then
                        JokerDisplay.Definitions[key:sub(2)] = item
                    else
                        local lk = "j_lovely_" .. key
                        local pk = "j_poke_" .. key
                        if lovely_center(pk) and not lovely_center(lk) then
                            JokerDisplay.Definitions[pk] = item
                        else
                            JokerDisplay.Definitions[lk] = item
                        end
                    end
                end
            end
        end
    end
end

-- 3b. 数值为空时隐去显示：排队补算，每 0.1 秒最多两张，避免每帧全量重算
if not _G.__lovely_jd_refresh_hook and JokerDisplay and Card and Card.update_joker_display then
    _G.__lovely_jd_refresh_hook = true

    local queue = {}
    local queued = {}
    local next_pump = 0
    local update_ref = Card.update_joker_display

    function Card:update_joker_display(force_update, force_reload, _from)
        local values = self.joker_display_values
        if values and values.disabled and not force_update and self.joker_display_installed
            and G.jokers and self.area == G.jokers and not queued[self]
            and JokerDisplay.config and JokerDisplay.config.enabled then
            queued[self] = true
            queue[#queue + 1] = self
        end
        if #queue > 0 and G.STATE ~= G.STATES.HAND_PLAYED then
            local now = (G.TIMERS and G.TIMERS.REAL) or 0
            if now >= next_pump then
                next_pump = now + 0.1
                for _ = 1, 2 do
                    local card = table.remove(queue, 1)
                    if not card then break end
                    queued[card] = nil
                    if not card.gone and card.area == G.jokers and card.ability then
                        card:calculate_joker_display()
                    end
                end
            end
        end
        return update_ref(self, force_update, force_reload, _from)
    end
end

-- 4. 负片小丑不占格子，购买时不再按当前空位拦截
if G and G.FUNCS and G.FUNCS.check_for_buy_space and not G.FUNCS.lovely_negative_space then
    G.FUNCS.lovely_negative_space = true
    local orig_check_space = G.FUNCS.check_for_buy_space
    G.FUNCS.check_for_buy_space = function(card)
        if card and card.ability and card.ability.set == 'Joker'
            and card.edition and card.edition.negative then
            return true
        end
        return orig_check_space(card)
    end
end

-- 5. 充能硬上限（针对蓝天能量）
-- 主 Mod 的蓝天能量（c_poke_bird_energy，etype = "Bird"）有两个特权：
--   1. 对任何属性的宝可梦都有效，且不吃无色惩罚；
--   2. can_increase_energy 里遇到 etype == "Bird" 直接放行，所以能无限叠。
-- 这里给"带 lovely_energy_cap 字段的卡"补一条硬上限：
-- 无论是普通能量还是蓝天能量，能量总数都不会超过 cap + 券加成 + e_limit_up。
-- 因为 cap 用 3（等于默认上限），卡面 Energy n/3 的显示和它始终一致。
if pokermon and pokermon.energy and not pokermon.energy.lovely_capped then
    pokermon.energy.lovely_capped = true

    local function lovely_energy_cap(card)
        local center = card and card.config and card.config.center
        local base = center and center.lovely_energy_cap
        if not base then return nil end
        local extra = (type(card.ability.extra) == "table" and card.ability.extra.e_limit_up) or 0
        return base + ((G.GAME or {}).poke_energy_plus or 0) + extra
    end

    local orig_can_increase = pokermon.energy.can_increase_energy
    pokermon.energy.can_increase_energy = function(card, etype)
        local cap = lovely_energy_cap(card)
        if cap and pokermon.energy.get_total_energy(card) >= cap then return false end
        return orig_can_increase(card, etype)
    end

    local orig_modify = pokermon.energy.modify
    pokermon.energy.modify = function(card, etype, amount, silent)
        if not amount then amount = 1 end
        local cap = lovely_energy_cap(card)
        if cap then
            local room = cap - pokermon.energy.get_total_energy(card)
            -- 只填充剩余空间，避免蓝天能量把计数推过上限（计数和数值必须同步，否则进化会重放多了）
            if room <= 0 then return end
            if amount > room then amount = room end
        end
        return orig_modify(card, etype, amount, silent)
    end
end

-- 6. 诊断：把新叶喵一家的注册结果打到控制台，方便核对（可整段删除）
if G and G.P_CENTERS then
    print('[Lovemon] mod prefix = ' .. tostring(SMODS.current_mod.prefix))
    for _, key in ipairs({
        'j_lovely_sprigatito', 'j_lovely_floragato', 'j_lovely_meowscarada',
    }) do
        local v = G.P_CENTERS[key]
        print(string.format('[Lovemon] %s | %s | stage=%s | atlas=%s',
            key, v and 'OK' or 'MISSING', v and tostring(v.stage), v and tostring(v.atlas)))
    end
end

-- 7. 跨 Mod 家族合并：图鉴里把同一家的卡并成一条
if pokermon and pokermon.add_family and pokermon.get_family_list then
    local lovely_merged_families = {
        { "kubfu", "urshifu_single_strike", "urshifu_rapid_strike",
          "gmax_urshifu_single_strike", "gmax_urshifu_rapid_strike" },
    }
    for _, fam in ipairs(lovely_merged_families) do
        local present = false
        for _, name in ipairs(fam) do
            if next(pokermon.get_family_list(name) or {}) then
                present = true
                break
            end
        end
        if present then
            local ok = pcall(pokermon.add_family, fam)
            if not ok then
                print('[Lovemon] 家族合并失败: ' .. tostring(fam[1]))
            end
        end
    end
end

-- 9. 图鉴防护：家族列表里的键按实际注册情况解析（跨 Mod 家族会拼出不存在的键），解析不到的剔除
if pokermon and pokermon.get_family_keys then
    local lovely_family_keys_ref = pokermon.get_family_keys
    local lovely_key_prefixes = {
        "j_poke_", "j_lovely_", "j_agar_", "j_Gem_", "j_maelmc_",
        "j_nacho_", "j_sonfive_", "j_four_fingers_",
    }
    local function lovely_resolve_key(key)
        if type(key) ~= "string" then return nil end
        if G.P_CENTERS[key] then return key end
        local bare = key:match("^[jc]_[%a%d]+_(.+)$")
        if not bare then return nil end
        for _, p in ipairs(lovely_key_prefixes) do
            if G.P_CENTERS[p .. bare] then return p .. bare end
        end
        local found = {}
        for k in pairs(G.P_CENTERS) do
            if k:match("^j_%a+_" .. bare .. "$") or k:match("^c_%a+_" .. bare .. "$") then
                found[#found + 1] = k
            end
        end
        table.sort(found)
        return found[1]
    end
    pokermon.get_family_keys = function(card)
        local keys = lovely_family_keys_ref(card)
        if type(keys) ~= "table" or not G.P_CENTERS then return keys end
        local out, seen = {}, {}
        for _, k in ipairs(keys) do
            local raw = (type(k) == "table" and k.key) or k
            local form = (type(k) == "table") and k.form or nil
            local key = lovely_resolve_key(raw)
            local id = key and (key .. "\0" .. tostring(form)) or nil
            if id and not seen[id] then
                seen[id] = true
                if type(k) == "table" then
                    local copy = {}
                    for kk, vv in pairs(k) do copy[kk] = vv end
                    copy.key = key
                    out[#out + 1] = copy
                else
                    out[#out + 1] = key
                end
            end
        end
        if #out == 0 then return keys end
        return out
    end
end

assert(SMODS.load_file("src/dex_links.lua"))()

-- 搭档宝可梦与普通形态视为同一只，互相占位（拥有其中一个就不能再刷出另一个）
if pokermon and pokermon.family_present and pokermon.get_family_list and not _G.__lovely_partner_same_family then
    _G.__lovely_partner_same_family = true
    local original_family_present = pokermon.family_present
    local original_family_keys = pokermon.get_family_keys

    local function family_names(base)
        local out = {}
        for _, v in ipairs(pokermon.get_family_list(base) or {}) do
            out[#out + 1] = type(v) == "table" and v.key or v
        end
        return out
    end

    local function partner_group(center)
        if not (center and center.name) then return end
        local function in_group(base, partner)
            local list = family_names(base)
            for _, n in ipairs(list) do
                if n == center.name then return list, partner, base end
            end
            if center.name == partner then return list, partner, base end
        end
        local list, partner, base = in_group("eevee", "partner_eevee")
        if not list then list, partner, base = in_group("pikachu", "partner_pikachu") end
        return list, partner, base
    end

    pokermon.family_present = function(center)
        if not center then return false end
        if SMODS.showman(center.key) or next(SMODS.find_card("j_poke_pokedex")) then return false end
        local list, partner = partner_group(center)
        if list then
            local names = {}
            for _, n in ipairs(list) do names[n] = true end
            names[partner] = true
            for key in pairs((G.GAME and G.GAME.used_jokers) or {}) do
                local owned = G.P_CENTERS and G.P_CENTERS[key]
                if owned and owned.name and names[owned.name] then return true end
            end
            return false
        end
        return original_family_present(center)
    end

    if original_family_keys then
        pokermon.get_family_keys = function(card)
            local keys = original_family_keys(card)
            local center = card and card.config and card.config.center
            local list, partner, base = partner_group(center)
            if not list then return keys end
            local out, seen = {}, {}
            local function push(k)
                if not k then return end
                local id = type(k) == "table" and (tostring(k.key) .. "\0" .. tostring(k.form or 0)) or tostring(k)
                if not seen[id] then
                    seen[id] = true
                    out[#out + 1] = k
                end
            end
            for _, k in ipairs(keys or {}) do push(k) end
            local base_center = G.P_CENTERS["j_poke_" .. base]
            if base_center then
                local normal_keys = original_family_keys({ config = { center = base_center, center_key = base_center.key } })
                for _, k in ipairs(normal_keys or {}) do push(k) end
            end
            local partner_key = "j_lovely_" .. partner
            if G.P_CENTERS[partner_key] then push(partner_key) end
            if #out > 0 then return out end
            return keys
        end
    end
end

assert(SMODS.load_file("src/credit_line.lua"))()
assert(SMODS.load_file("src/settings.lua"))()

if not _G.__lovely_partner_starter_pack_patch then
    _G.__lovely_partner_starter_pack_patch = true
    local function install_starter_pack_partner()
        local pack = (SMODS.Centers and SMODS.Centers.p_poke_pokepack_starter_pack)
            or (G.P_CENTERS and G.P_CENTERS.p_poke_pokepack_starter_pack)
        if not pack or pack.__lovely_partner_pack or not pack.create_card then return end
        local original = pack.create_card
        pack.__lovely_partner_pack = true
        pack.create_card = function(self, card, i)
            if i ~= 4 then return original(self, card, i) end
            local pika_eevee = {}
            local seen = {}
            for _, v in ipairs(G.P_CENTER_POOLS["Joker"]) do
                if (v.name == "pikachu" or v.name == "eevee"
                    or v.key == "j_lovely_partner_pikachu" or v.key == "j_lovely_partner_eevee")
                    and not pokermon.family_present(v) then
                    if not seen[v.key] then
                        seen[v.key] = true
                        pika_eevee[#pika_eevee + 1] = v.key
                    end
                end
            end
            for _, key in ipairs({ "j_lovely_partner_pikachu", "j_lovely_partner_eevee" }) do
                local c = G.P_CENTERS[key]
                if c and not seen[key] and not pokermon.family_present(c) then
                    seen[key] = true
                    pika_eevee[#pika_eevee + 1] = key
                end
            end
            local pack_key
            if #pika_eevee > 0 then
                pack_key = pseudorandom_element(pika_eevee, pseudoseed("pikaeevee"))
            elseif G.P_CENTERS["j_poke_caterpie"] then
                pack_key = "j_poke_caterpie"
            end
            local temp_card = { area = G.pack_cards, key = pack_key, no_edition = true, skip_materialize = true }
            return SMODS.create_card(temp_card)
        end
    end
    install_starter_pack_partner()
    if Game and Game.start_run and not _G.__lovely_partner_pack_hook then
        _G.__lovely_partner_pack_hook = true
        local prev_start_run = Game.start_run
        function Game:start_run(...)
            install_starter_pack_partner()
            return prev_start_run(self, ...)
        end
    end
end
