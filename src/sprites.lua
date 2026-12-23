-- 坐标从 0 开始，1x 和 2x 共用。icon.png 由 main.json 加载。
-- 小丑牌第 0 行：古月鸟 0–2，羁绊甲贺忍蛙 3–4，音箱洛托姆 5，奶仙啵啵 6，
-- 替身 7，断尾 8，露莎米奈 9，超极巨化闪焰王牌 10–11，超极巨化千面避役 12–13、超极巨化轰擂金刚猩 14–15。双格依次为底图和前景。
-- 第 1–4 行：古月鸟的红桃、方块、黑桃、梅花，各行从 2 到 A。
-- Pokermon 通过普通图集键加 Shiny 查找闪光图集。
SMODS.Atlas { key = "jokers",      path = "jokers.png",       px = 71, py = 95 }
SMODS.Atlas { key = "jokersShiny", path = "shiny_jokers.png", px = 71, py = 95 }
SMODS.Atlas { key = "pikachu_costumes", path = "pikachu_costumes.png", px = 71, py = 95 }
SMODS.Atlas { key = "pikachu_costumes_shiny", path = "pikachu_costumes_shiny.png", px = 71, py = 95 }

-- 0–7：靛蓝色宝珠、朱红色宝珠、大白宝玉、大白金宝玉、文柚果、音箱、奇异球、皮皮玩偶。
SMODS.Atlas { key = "consumables", path = "consumables.png", px = 71, py = 95 }

-- 牌组与牌套同序：御三家、零之秘宝、反转世界、火箭队、洗翠。
SMODS.Atlas { key = "backs",   path = "backs.png",   px = 71, py = 95 }
SMODS.Atlas { key = "sleeves", path = "sleeves.png", px = 71, py = 95 }

-- 任务缩略图按列排列，盲注每行 21 帧。保留任务界面使用的原图集键。
SMODS.Atlas { key = "legend_quests", path = "quests.png", px = 71, py = 95 }
SMODS.Atlas {
    key = "legends",
    path = "boss_blinds.png",
    atlas_table = "ANIMATION_ATLAS",
    px = 34, py = 34, frames = 21,
}

-- Let's Go partner cards, Pikachu then Eevee.
SMODS.Atlas {key="partners",path="partners.png",px=71,py=95}
SMODS.Atlas {key="partnersShiny",path="shiny_partners.png",px=71,py=95}
