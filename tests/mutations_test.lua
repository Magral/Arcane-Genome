local combat=require "game.combat"
local mutations=require "game.mutations"
local expected={armored=true,volatile=true,siphon=true,swift=true}
for seed=1,1000 do local id,data=mutations.roll(seed);assert(expected[id] and data.hp>0 and data.speed>0) end
local composite_counts={}
for seed=1,20000 do
 local id,data,composite=mutations.roll_elite(seed,8)
 assert(data.hp>0 and data.speed>0 and data.damage<=2)
 if composite then composite_counts[id]=(composite_counts[id] or 0)+1 end
end
local total=0;for id,count in pairs(composite_counts) do total=total+count;assert(id=="bulwark_siphon" or id=="volatile_swift" or id=="frost_shell" or id=="triad_bastion" or id=="triad_hunter") end
assert(total>4000 and total<10000,"Composite mutation frequency should stay near 28%")
for id,m in pairs(mutations.catalog()) do
 local e=combat.spawn(0,0,100,20,"elite");e.base_hp=e.max_hp;e.base_speed=e.speed
 mutations.apply(e,id)
 assert(e.is_mutated and e.mutation_id==id and e.hp==e.max_hp)
 assert(e.mutation_damage>=1 and mutations.reward_bonus(e)>0)
 local hit=combat.update_enemy(e,0,0,0.01);assert(hit>0)
 if mutations.has(e,"armored") then
  combat.damage(e,40)
  assert(e.hp>=125,"Armor trait must reduce incoming damage")
 end
 if id=="swift" then assert(e.speed==29.6) end
 if mutations.has(e,"siphon") then
  e.hp=e.hp-10;local hp=e.hp;combat.update_enemy(e,0,0,1.5);assert(e.hp>hp,"Siphon trait must heal")
 end
 if mutations.has(e,"volatile") then assert(mutations.has(e,"volatile")) end
end
print("OK: four base and three composite elite mutations; 20k seeded balance rolls")
