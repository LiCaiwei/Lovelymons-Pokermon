local this_mod = SMODS.current_mod
local config = this_mod.config
if config.ash_bgm == nil then config.ash_bgm = true end
if config.quest_cries == nil then config.quest_cries = true end
if config.axew_family_gong == nil then config.axew_family_gong = false end

local function ash_present()
    local cards = G.jokers and G.jokers.cards
    if not cards then return false end
    for i = 1, #cards do
        local c = cards[i]
        local key = c and c.config and c.config.center and c.config.center.key
        if key == "j_lovely_greninja_ash" then return true end
    end
    return false
end

SMODS.Sound {
    key = "lovelyashmusic",
    path = "lovelyashmusic.ogg",
    pitch = 1,
    volume = 0.62,
    select_music_track = function(self)
        if config.ash_bgm == false then return end
        if not ash_present() then return end
        return 100
    end,
}

for _, name in ipairs({ "kyogre", "groudon", "giratina", "xerneas", "yveltal" }) do
    SMODS.Sound {
        key = "cry_" .. name,
        path = "cry_" .. name .. ".ogg",
        pitch = 1,
        volume = 1,
    }
end

local suppress_axew_gong = false
local original_update_hand_text = update_hand_text

function update_hand_text(config, vals, ...)
    if suppress_axew_gong and type(config) == "table" and config.sound == "gong" then
        config.sound = nil
    end
    return original_update_hand_text(config, vals, ...)
end

for _, key in ipairs({ "j_poke_axew", "j_poke_fraxure", "j_poke_haxorus" }) do
    local center = SMODS.Centers[key] or (G.P_CENTERS and G.P_CENTERS[key])
    if center and type(center.calculate) == "function" and not center.__lovely_axew_gong_hook then
        local original_calculate = center.calculate
        center.__lovely_axew_gong_hook = true
        center.calculate = function(self, card, context, ...)
            local muted = config.axew_family_gong == false
                and context
                and context.modify_hand
                and (context.scoring_name == card.ability.extra.targets[1][1]
                    or context.scoring_name == card.ability.extra.targets[2][1])
            if muted then suppress_axew_gong = true end
            local result = original_calculate(self, card, context, ...)
            suppress_axew_gong = false
            return result
        end
    end
end

local function toggle_row(label_key, ref_value)
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.2 },
        nodes = {
            create_toggle {
                label = localize(label_key),
                ref_table = config,
                ref_value = ref_value,
                scale = 0.9,
                w = 4.5,
                label_scale = 0.4,
            },
        },
    }
end

local function ash_row()
    return toggle_row("lovely_config_ash_bgm", "ash_bgm")
end

local function cry_row()
    return toggle_row("lovely_config_quest_cries", "quest_cries")
end

local function axew_gong_row()
    return toggle_row("lovely_config_axew_family_gong", "axew_family_gong")
end

local function pikachu_costume_row()
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.2 },
        nodes = {
            create_toggle {
                label = localize("lovely_config_pikachu_costume"),
                ref_table = config,
                ref_value = "pikachu_costume",
                callback = G.FUNCS.lovemon_pikachu_costume_style_toggle,
                scale = 0.9,
                w = 4.5,
                label_scale = 0.4,
            },
        },
    }
end

local function pikachu_hat_row()
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.2 },
        nodes = {
            create_toggle {
                label = localize("lovely_config_pikachu_hat"),
                ref_table = config,
                ref_value = "pikachu_hats",
                callback = G.FUNCS.lovemon_pikachu_hat_toggle,
                scale = 0.9,
                w = 4.5,
                label_scale = 0.4,
            },
        },
    }
end

local function ash_page()
    return {
        n = G.UIT.ROOT,
        config = { r = 0.1, minw = 7.5, minh = 6.2, align = "cm", colour = G.C.BLACK, emboss = 0.05 },
        nodes = { ash_row(), cry_row(), axew_gong_row(), pikachu_costume_row(), pikachu_hat_row() },
    }
end

local BILIBILI_URL = "https://space.bilibili.com/1264781032"
local GITHUB_URL = "https://github.com/LiCaiwei/Lovelymons-Pokermon"

function G.FUNCS.lovely_open_bilibili()
    love.system.openURL(BILIBILI_URL)
end

function G.FUNCS.lovely_open_github()
    love.system.openURL(GITHUB_URL)
end

local function github_row()
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.15 },
        nodes = {
            UIBox_button({
                button = "lovely_open_github",
                label = { "GitHub" },
                minw = 2.6,
                minh = 0.75,
                scale = 0.42,
                colour = HEX("24292F"),
                text_colour = G.C.WHITE,
            }),
        },
    }
end

local function bilibili_row()
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.15 },
        nodes = {
            UIBox_button({
                button = "lovely_open_bilibili",
                label = { localize("lovely_bilibili") },
                minw = 2.6,
                minh = 0.75,
                scale = 0.42,
                colour = HEX("00A1D6"),
                text_colour = G.C.WHITE,
            }),
        },
    }
end

local function flexible_spacer()
    return {
        n = G.UIT.R,
        config = { align = "cm", filler = true },
        nodes = {
            { n = G.UIT.B, config = { w = 0.1, h = 0.1 } },
        },
    }
end

local previous_custom_ui = this_mod.custom_ui
this_mod.custom_ui = function(mod_nodes)
    if type(previous_custom_ui) == "function" then
        previous_custom_ui(mod_nodes)
    end
    mod_nodes[#mod_nodes + 1] = flexible_spacer()
    mod_nodes[#mod_nodes + 1] = github_row()
    mod_nodes[#mod_nodes + 1] = bilibili_row()
end

this_mod.extra_tabs = function()
    return {
        {
            label = localize("lovely_tab_extra"),
            tab_definition_function = function()
                return ash_page()
            end,
        },
    }
end

return { enabled = true }
