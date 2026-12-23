local family = assert(SMODS.load_file("src/galar_enhancements.lua"))()(true)
local giant = family.list[4]
if giant then
    giant.atlas = "jokers"
    giant.poke_no_custom_atlas = true
    giant.pos = {x=13, y=2}
    giant.soul_pos = {x=14, y=2}
end
return family
