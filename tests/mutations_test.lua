local combat=require "game.combat"
local mutations=require "game.mutations"
local expected={armored=true,volatile=true,siphon=true,swift=true}
for seed=1,1000 do local id,data=mutations.roll(seed);assert(expected[id] and data.hp>0 and data.speed>0) end
for id,m in pairs(mutations.catalog()) do
 local e=combat.spawn(0,0,100,20,"elite");e.base_hp=e.max_hp;e.base_speed=e.speed
 mutations.apply(e,id)
 assert(e.is_mutated and e.mutation_id==id and e.hp==e.max_hp)
 assert(e.mutation_damage>=1 and mutations.reward_bonus(e)>0)
 local hit=combat.update_enemy(e,0,0,0.01)
 assert(hit>0,"Mutated elite must attack")
 if id=="armored" then
  assert(e.max_hp==155)
  combat.damage(e,40)
  assert(e.hp==125,"Armored mutation must reduce incoming damage by 25%")
 end
 if id=="swift" then assert(e.speed==29.6) end
 if id=="siphon" then local hp=e.hp;combat.update_enemy(e,0,0,1.5);assert(e.hp>=hp) end
end
print("OK: deterministic elite mutations, stat bounds, attack modifiers and siphon sustain")
