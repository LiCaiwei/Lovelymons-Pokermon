local mega_links = {
    {
        base_key = "j_poke_excadrill",
        base_prefix = "poke",
        mega_name = "mega_excadrill",
        mega_key = "j_lovely_mega_excadrill",
        previous_key = "j_poke_excadrill",
        previous_name = "excadrill",
        fallback_previous_key = "j_lovely_excadrill",
    },
    {
        base_key = "j_nacho_golisopod",
        base_prefix = "nacho",
        mega_name = "mega_golisopod",
        mega_key = "j_lovely_mega_golisopod",
        previous_key = "j_nacho_golisopod",
        previous_name = "golisopod",
        fallback_previous_key = "j_lovely_golisopod",
    },
    {
        base_key = "j_lovely_floette_eternal",
        base_prefix = "lovely",
        mega_name = "mega_floette",
        mega_key = "j_lovely_mega_floette",
        previous_key = "j_lovely_floette_eternal",
        previous_name = "floette_eternal",
        fallback_previous_key = "j_lovely_floette",
    },
}

local by_base = {}
local by_mega = {}

for _, link in ipairs(mega_links) do
    link.forward_key = "j_" .. link.base_prefix .. "_" .. link.mega_name
    by_base[link.base_key] = link
    by_mega[link.mega_key] = link
end

local function ensure_links()
    if not G.P_CENTERS then return end
    for _, link in ipairs(mega_links) do
        local base = G.P_CENTERS[link.base_key]
        if base and G.P_CENTERS[link.mega_key] then
            link.forward_key = "j_" .. (base.poke_custom_prefix or link.base_prefix) .. "_" .. link.mega_name
            if not base.megas then
                base.megas = { link.mega_name }
            end
        end
    end
end

if pokermon and not _G.__lovely_mega_links_hook then
    _G.__lovely_mega_links_hook = true

    ensure_links()

    local old_get_mega = pokermon.get_mega
    if old_get_mega then
        pokermon.get_mega = function(card)
            ensure_links()
            return old_get_mega(card)
        end
    end

    local old_add_tooltip = pokermon.add_mega_evolution_tooltip
    if old_add_tooltip then
        pokermon.add_mega_evolution_tooltip = function(center, info_queue)
            ensure_links()
            return old_add_tooltip(center, info_queue)
        end
    end

    local old_get_previous_evo = pokermon.get_previous_evo
    if old_get_previous_evo then
        pokermon.get_previous_evo = function(card, full_key)
            local center = card and card.config and card.config.center
            local link = center and by_mega[center.key]
            if link and G.P_CENTERS[link.previous_key] then
                return full_key and link.previous_key or link.previous_name
            end
            return old_get_previous_evo(card, full_key)
        end
    end

    local old_backend_evolve = pokermon.backend_evolve
    if old_backend_evolve then
        pokermon.backend_evolve = function(card, to_key, ...)
            ensure_links()
            local center = card and card.config and card.config.center
            local key = center and center.key
            local forward = key and by_base[key]
            if forward and to_key == forward.forward_key and G.P_CENTERS[forward.mega_key] then
                to_key = forward.mega_key
            end

            local backward = key and by_mega[key]
            if backward and to_key == backward.fallback_previous_key
                and G.P_CENTERS[backward.previous_key] then
                to_key = backward.previous_key
            end

            return old_backend_evolve(card, to_key, ...)
        end
    end

    local mega_stone = G.P_CENTERS and G.P_CENTERS.c_poke_megastone
    if mega_stone and mega_stone.in_pool and not mega_stone.__lovely_mega_links_pool_hook then
        mega_stone.__lovely_mega_links_pool_hook = true
        local old_in_pool = mega_stone.in_pool
        mega_stone.in_pool = function(...)
            ensure_links()
            return old_in_pool(...)
        end
    end
end
