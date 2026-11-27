local boss=require "game.boss"
local biome=require "game.biome"
local seen={}
for _,id in ipairs({"verdant","ashen","glacial","storm"}) do
 local data=biome.get(id);assert(data.id==id and data.enemy_hp>0 and data.enemy_speed>0);seen[id]=true
end
assert(seen.verdant and seen.ashen and seen.glacial and seen.storm)
local first=biome.roll(4242)
assert(biome.roll(4242).id==first.id and biome.roll(4242,first.id).id~=first.id)
local enemy={max_hp=100,hp=100,speed=20};biome.apply_enemy(enemy,"ashen")
assert(enemy.max_hp==112 and enemy.hp==112 and enemy.speed>20 and enemy.biome=="ashen")
local expected={verdant="roots",ashen="eruption",glacial="shatter",storm="cross"}
for _,id in ipairs({"verdant","ashen","glacial","storm"}) do
 local b=boss.spawn(123,4,id)
 assert(b.kind=="boss" and b.max_hp>200)
 b.special_cooldown=0
 local hit,event=boss.update(b,500,500,0.01)
 assert(event and event.kind=="telegraph" and event.attack==expected[id],"Each biome boss needs a unique telegraphed attack")
 assert(b.telegraph and b.telegraph.remaining>0)
 local shape=b.telegraph
 local before=shape.remaining
 boss.update(b,500,500,0.2)
 assert(shape.remaining<before,"Telegraph countdown must advance")
 b.hp=b.max_hp*0.49
 local base_speed=b.speed
 boss.update(b,1000,1000,0.1)
 assert(b.boss_phase==2 and b.speed>base_speed)
 assert(boss.damage_multiplier(b)==0.88)
end
local b=boss.spawn(123,4,"glacial");b.x,b.y=0,0;b.attack_cooldown=0;b.special_cooldown=10
assert(boss.update(b,10,10,0.01)>0,"Boss contact damage must remain active")
print("OK: four unique boss telegraphs, phase transitions, biome scaling and contact damage")
