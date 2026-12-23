local this_mod = SMODS.current_mod

local tile_colour_enabled = G.C.GREY
local tile_colour_disabled = mix_colours(G.C.GREY, G.C.UI.BACKGROUND_INACTIVE, 0.3)
local text_colour_enabled = G.C.WHITE
local text_colour_disabled = G.C.UI.TEXT_INACTIVE
local backdrop_colour_enabled = mix_colours(G.C.GREY, G.C.BLACK, 0.3)
local backdrop_colour_disabled = mix_colours(G.C.UI.BACKGROUND_INACTIVE, G.C.BLACK, 0.3)
local outline_colour_enabled = mix_colours(tile_colour_enabled, G.C.BLACK, 0.5)
local outline_colour_disabled = mix_colours(tile_colour_disabled, G.C.BLACK, 0.5)

local function apply_centers(config_key, enabled)
    for _, center in pairs(G.P_CENTERS) do
        if center.lovely_config_key == config_key then
            center.no_collection = (not enabled) or center.lovely_hide_collection == true
        end
    end
end

function G.FUNCS.lovely_toggle_settings_tile(e)
    e.config.ref_table[e.config.ref_value] = not e.config.ref_table[e.config.ref_value]
    local enabled = e.config.ref_table[e.config.ref_value]
    apply_centers(e.config.ref_value, enabled)

    e.config.colour = enabled and backdrop_colour_enabled or backdrop_colour_disabled
    e.config.outline_colour = enabled and outline_colour_enabled or outline_colour_disabled
    e.children[1].config.colour = enabled and tile_colour_enabled or tile_colour_disabled
    e.children[2].children[1].children[1].config.colour = enabled and text_colour_enabled or text_colour_disabled

    if SMODS.save_mod_config then
        pcall(SMODS.save_mod_config, this_mod)
    end
end

local function center_for(key)
    return (G.P_CENTERS and G.P_CENTERS[key]) or SMODS.Centers[key]
end

local function build_tile(faces, config_key)
    local enabled = lovely_config[config_key] ~= false
    local n = math.max(#faces, 1)
    local area = CardArea(0, 0, G.CARD_W * (2 - 1 / n), G.CARD_H, { card_limit = n, type = "title" })
    for _, face in ipairs(faces) do
        local center = G.P_CENTERS[face.key]
        if center then
            local c = Card(0, 0, G.CARD_W, G.CARD_H, nil, center,
                { bypass_discovery_center = true, bypass_discovery_ui = true })
            c.states.visible = true
            if face.form and face.form ~= 0 then
                c.ability.extra = c.ability.extra or {}
                c.ability.extra.form = face.form
                if center.set_sprites then center:set_sprites(c) end
            end
            area:emplace(c)
        end
    end

    return {
        n = G.UIT.C,
        config = {
            r = 0.1,
            padding = 0.025,
            emboss = 0.05,
            colour = enabled and backdrop_colour_enabled or backdrop_colour_disabled,
            outline = 1,
            outline_colour = enabled and outline_colour_enabled or outline_colour_disabled,
            button = "lovely_toggle_settings_tile",
            ref_table = lovely_config,
            ref_value = config_key,
            hover = true,
        },
        nodes = {
            {
                n = G.UIT.R,
                config = {
                    align = "cm",
                    r = 0.1,
                    minw = G.CARD_W * 2,
                    padding = 0.1,
                    emboss = 0.1,
                    colour = enabled and tile_colour_enabled or tile_colour_disabled,
                },
                nodes = { { n = G.UIT.O, config = { object = area } } },
            },
            {
                n = G.UIT.R,
                config = { align = "cm", minw = G.CARD_W * 2, padding = 0.05 },
                nodes = {
                    { n = G.UIT.C, nodes = {
                        { n = G.UIT.T, config = {
                            text = localize { type = "name_text", set = center_for(faces[1].key).set, key = faces[1].key },
                            colour = enabled and text_colour_enabled or text_colour_disabled,
                            scale = 0.4,
                        } },
                    } },
                },
            },
        },
    }
end

local function spacer()
    return { n = G.UIT.B, config = { w = 0.2, h = 3.5 } }
end

local titles = {"普通宝可梦", "传说宝可梦", "超级进化", "超极巨化", "道具"}
local function category(c, key)
    if key:find("partner_pikachu", 1, true) or key:find("partner_eevee", 1, true) then return 1 end
    if key:find("_gmax_", 1, true) or c.rarity == "agar_gmax" then return 4 end
    if key:find("greninja_ash", 1, true) or c.rarity == "lovely_bond" then return 3 end
    if key:find("_mega_", 1, true) or c.stage == "Mega" or c.rarity == "poke_mega" then return 3 end
    if c.stage == "Legendary" or c.rarity == 4 or c.rarity == "Legendary"
        or key:find("_primal_", 1, true) or key:find("_origin", 1, true) then return 2 end
    return 1
end

local function pages_for_config()
    local groups = {{},{},{},{},{}}
    local function add(idx, faces, id, parent)
        if lovely_config[id] == nil then lovely_config[id] = not parent or lovely_config[parent] ~= false end
        for _, face in ipairs(faces) do
            local c = center_for(face.key)
            if c and (c.mod == this_mod or face.key:match("^[jc]_lovely_") or c.lovely_config_key) then
                c.lovely_config_key = id
                c.no_collection = (not lovely_config[id]) or c.lovely_hide_collection == true
            end
        end
        table.insert(groups[idx], {faces=faces,config_key=id})
    end
    for _, fam in ipairs(this_mod.lovely_families) do
        local parts = {{},{},{},{}}
        local first
        local skip_keys = {}
        local fam_has = {}
        for _, face in ipairs(fam.faces) do fam_has[face.key] = true end
        if fam_has["j_lovely_primal_kyogre"] then
            skip_keys["j_agar_kyogre"] = true
            skip_keys["j_poke_kyogre"] = true
        end
        if fam_has["j_lovely_primal_groudon"] then
            skip_keys["j_agar_groudon"] = true
            skip_keys["j_poke_groudon"] = true
        end
        for _, face in ipairs(fam.faces) do
            local c = center_for(face.key)
            if c and not skip_keys[face.key] then
                local idx = category(c,face.key)
                first = first or idx
                table.insert(parts[idx],face)
            end
        end
        for idx, faces in ipairs(parts) do
            if #faces > 0 then
                local key = idx == first and fam.config_key or faces[1].key
                add(idx,faces,key,fam.config_key)
            end
        end
    end
    for _, name in ipairs({"rare_candy","blueorb","redorb","lustrousglobe","griseouscore","sitrusberry","stereo","strangeball","dollstage"}) do
        local key = "c_lovely_" .. name
        if center_for(key) then add(5,{{key=key}},key) end
    end
    local pages = {}
    for idx, group in ipairs(groups) do
        local count = math.ceil(#group / 6)
        for page=1,count do
            local items = {}
            for i=(page-1)*6+1,math.min(page*6,#group) do items[#items+1] = group[i] end
            pages[#pages+1] = {title=titles[idx] .. " " .. page .. "/" .. count,items=items}
        end
    end
    return pages
end

local function create_grid(page_num)
    local pages = pages_for_config()
    local total = math.max(1,#pages)
    local page = pages[page_num] or {title=titles[1],items={}}
    local families = page.items

    local page_options = {}
    for i = 1, total do
        page_options[#page_options + 1] = localize("k_page") .. " " .. i .. "/" .. total
    end

    local first_row = { n = G.UIT.R, config = { align = "cm" }, nodes = { spacer() } }
    local second_row = { n = G.UIT.R, config = { align = "cm" }, nodes = { spacer() } }

    for i = 1, #families do
        local fam = families[i]
        local idx = i
        local row = idx <= 3 and first_row or second_row
        row.nodes[#row.nodes + 1] = build_tile(fam.faces or fam.keys, fam.config_key)
        row.nodes[#row.nodes + 1] = spacer()
    end

    return {
        n = G.UIT.ROOT,
        config = { colour = G.C.CLEAR },
        nodes = {
            {
                n = G.UIT.C,
                nodes = {
                    {
                        n = G.UIT.R,
                        config = { align = "cm", padding = 0.2 },
                        nodes = {
                            { n = G.UIT.T, config = { text = page.title, colour = G.C.UI.TEXT, scale = 0.5 } },
                        },
                    },
                    first_row,
                    second_row,
                    {
                        n = G.UIT.R,
                        config = { align = "cm", padding = 0.2 },
                        nodes = {
                            create_option_cycle({
                                options = page_options,
                                current_option = page_num,
                                opt_callback = "lovely_update_config_page",
                                scale = 0.8,
                                colour = G.C.RED,
                                cycle_shoulders = false,
                                no_pips = true,
                            }),
                        },
                    },
                },
            },
        },
    }
end

function G.FUNCS.lovely_update_config_page(e)
    if not e or not e.cycle_config then return end
    local wrap = G.OVERLAY_MENU:get_UIE_by_ID("lovely_grid_wrap")
    if not wrap then return end
    wrap.config.object:remove()
    wrap.config.object = UIBox {
        definition = create_grid(e.cycle_config.current_option),
        config = { parent = wrap, type = "cm" },
    }
    wrap.UIBox:recalculate()
end

function this_mod.config_tab()
    local grid = UIBox { definition = create_grid(1), config = { type = "cm" } }
    return {
        n = G.UIT.ROOT,
        config = { r = 0.1, minw = 14, minh = 8.5, align = "cm", colour = G.C.BLACK, emboss = 0.05 },
        nodes = { { n = G.UIT.O, config = { id = "lovely_grid_wrap", object = grid } } },
    }
end

this_mod.lovely_prepare_pages = pages_for_config

return { enabled = true }
