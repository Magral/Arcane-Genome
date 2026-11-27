-- Процедурные биомы: палитры, модификаторы противников и генетические события.
local M={}
local catalog={
 verdant={id="verdant",name="Изумрудный разлом",subtitle="Живая биомасса",floor={0.07,0.13,0.12},alt={0.09,0.18,0.14},accent={0.24,0.92,0.55},enemy_hp=1.05,enemy_speed=0.95,loot=0.05,boss="regrowth"},
 ashen={id="ashen",name="Пепельная пустошь",subtitle="Термические выбросы",floor={0.16,0.09,0.08},alt={0.22,0.12,0.09},accent={1,0.38,0.12},enemy_hp=1.12,enemy_speed=1.05,loot=0.08,boss="inferno"},
 glacial={id="glacial",name="Кристальная мерзлота",subtitle="Ледяные жилы",floor={0.07,0.12,0.2},alt={0.09,0.17,0.27},accent={0.32,0.82,1},enemy_hp=0.96,enemy_speed=0.9,loot=0.12,boss="frost"},
 storm={id="storm",name="Грозовой некрополь",subtitle="Разряды пустоты",floor={0.13,0.08,0.2},alt={0.19,0.11,0.28},accent={0.78,0.48,1},enemy_hp=1.08,enemy_speed=1.12,loot=0.1,boss="storm"}
}
local order={"verdant","ashen","glacial","storm"}
local function rng(seed)
 local s=(math.floor(seed)*104729)%2147483647;if s<=0 then s=s+2147483646 end
 return function() s=s*16807%2147483647;return s/2147483647 end
end
function M.catalog() return catalog end
function M.get(id) return catalog[id] or catalog.verdant end
function M.roll(seed,previous)
 local random=rng(seed)
 local choices={}
 for _,id in ipairs(order) do if id~=previous then choices[#choices+1]=id end end
 return catalog[choices[math.floor(random()*#choices)+1]]
end
function M.apply_enemy(enemy,id)
 local data=M.get(id)
 enemy.max_hp=math.max(1,math.floor(enemy.max_hp*data.enemy_hp))
 enemy.hp=enemy.max_hp
 enemy.speed=enemy.speed*data.enemy_speed
 enemy.base_speed=enemy.speed
 enemy.biome=id
 enemy.biome_loot=data.loot
 return enemy
end
function M.reward_bonus(id) return M.get(id).loot end
function M.boss_mutation(id) return M.get(id).boss end
return M
