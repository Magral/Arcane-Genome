local M={}
local catalog={
 armored={name="Панцирный",hp=1.55,speed=0.78,damage=1.25,loot=0.12,armor=0.25,color={0.85,0.72,0.42},traits={armored=true}},
 volatile={name="Нестабильный",hp=0.88,speed=1.18,damage=1.65,loot=0.2,color={1,0.35,0.18},traits={volatile=true}},
 siphon={name="Пожиратель",hp=1.18,speed=0.94,damage=1.12,loot=0.18,color={0.72,0.35,0.92},traits={siphon=true}},
 swift={name="Стремительный",hp=0.92,speed=1.48,damage=1.05,loot=0.14,color={0.3,0.85,1},traits={swift=true}},
 bulwark_siphon={name="Живой бастион",hp=1.72,speed=0.72,damage=1.42,loot=0.34,color={0.72,0.66,0.48},armor=0.2,traits={armored=true,siphon=true}},
 volatile_swift={name="Разрывной гонец",hp=0.82,speed=1.62,damage=1.92,loot=0.38,color={1,0.22,0.38},traits={volatile=true,swift=true}},
 frost_shell={name="Криопанцирь",hp=1.68,speed=0.86,damage=1.32,loot=0.32,color={0.38,0.82,1},armor=0.18,traits={armored=true,frost=true}}
}
catalog.triad_bastion={name="Триада бастиона",hp=1.85,speed=0.8,damage=1.55,loot=0.48,armor=0.2,color={0.9,0.5,0.8},traits={armored=true,siphon=true,volatile=true}}
catalog.triad_hunter={name="Триада охотника",hp=1.2,speed=1.65,damage=1.95,loot=0.48,color={1,0.4,0.2},traits={swift=true,siphon=true,volatile=true}}
local order={"armored","volatile","siphon","swift"}
local composites={"bulwark_siphon","volatile_swift","frost_shell"}
local function rng(seed)
 local s=(math.floor(seed)*48271)%2147483647
 if s<=0 then s=s+2147483646 end
 return function() s=s*16807%2147483647;return s/2147483647 end
end
function M.catalog() return catalog end
function M.roll(seed)
 local random=rng(seed);local id=order[math.floor(random()*#order)+1]
 return id,catalog[id]
end
function M.roll_elite(seed,depth)
 local random=rng(seed)
 if (depth or 1)>=6 and random()<0.12 then
  local id=random()<0.5 and "triad_bastion" or "triad_hunter"
  return id,catalog[id],true
 end
 if (depth or 1)>=4 and random()<0.28 then
  local id=composites[math.floor(random()*#composites)+1]
  return id,catalog[id],true
 end
 local id=order[math.floor(random()*#order)+1]
 return id,catalog[id],false
end
function M.apply(enemy,id)
 local mutation=catalog[id];if not mutation then return enemy end
 enemy.mutation_id=id;enemy.mutation_name=mutation.name
 enemy.base_hp=enemy.base_hp or enemy.max_hp;enemy.base_speed=enemy.base_speed or enemy.speed
 enemy.max_hp=math.max(1,math.floor(enemy.base_hp*mutation.hp));enemy.hp=enemy.max_hp
 enemy.speed=enemy.base_speed*mutation.speed;enemy.mutation_damage=mutation.damage
 enemy.mutation_loot=mutation.loot;enemy.mutation_armor=mutation.armor or 0
 enemy.mutation_traits=mutation.traits;enemy.is_mutated=true
 return enemy
end
function M.has(enemy,trait) return enemy and enemy.mutation_traits and enemy.mutation_traits[trait]==true or false end
function M.damage(enemy,base) return (base or 1)*(enemy.mutation_damage or 1) end
function M.reward_bonus(enemy) return enemy.mutation_loot or 0 end
return M
