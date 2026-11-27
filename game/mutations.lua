local M={}
local catalog={
 armored={name="Панцирный",hp=1.55,speed=0.78,damage=1.25,loot=0.12,color={0.85,0.72,0.42}},
 volatile={name="Нестабильный",hp=0.88,speed=1.18,damage=1.65,loot=0.2,color={1,0.35,0.18}},
 siphon={name="Пожиратель",hp=1.18,speed=0.94,damage=1.12,loot=0.18,color={0.72,0.35,0.92}},
 swift={name="Стремительный",hp=0.92,speed=1.48,damage=1.05,loot=0.14,color={0.3,0.85,1}}
}
local order={"armored","volatile","siphon","swift"}
local function rng(seed) local s=(math.floor(seed)*48271)%2147483647;if s<=0 then s=s+2147483646 end;return function() s=s*16807%2147483647;return s/2147483647 end end
function M.catalog() return catalog end
function M.roll(seed) local random=rng(seed);local id=order[math.floor(random()*#order)+1];return id,catalog[id] end
function M.apply(enemy,id)
 local m=catalog[id];if not m then return enemy end
 enemy.mutation_id=id;enemy.mutation_name=m.name
 enemy.base_hp=enemy.base_hp or enemy.max_hp;enemy.base_speed=enemy.base_speed or enemy.speed
 enemy.max_hp=math.max(1,math.floor(enemy.base_hp*m.hp));enemy.hp=enemy.max_hp
 enemy.speed=enemy.base_speed*m.speed;enemy.mutation_damage=m.damage;enemy.mutation_loot=m.loot;enemy.is_mutated=true
 return enemy
end
function M.damage(enemy,base) return (base or 1)*(enemy.mutation_damage or 1) end
function M.reward_bonus(enemy) return enemy.mutation_loot or 0 end
return M
