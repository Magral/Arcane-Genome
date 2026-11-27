local dungeon=require "game.dungeon"
local evolution=require "game.evolution"
local save=require "game.save"
local rare=0
for seed=1,5000 do
 local route=dungeon.generate(seed,8)
 for _,room in ipairs(route) do
  if room.id=="genesis_sanctum" then rare=rare+1;assert(room.rare and room.kind=="boss" and room.reward==2.5) end
 end
end
assert(rare>0,"Rare sanctum must be reachable through generated routes")
for seed=1,500 do
 local item=evolution.roll_legendary_item(seed)
 assert(item and item.rarity=="legendary" and item.id,"Rare boss reward must always be legendary")
end
local p=save.defaults()
p.meta.total_run_seconds=3600;p.meta.best_run_seconds=3600;p.meta.long_runs=1;p.meta.deepest_room=8
local storage={}
storage.save=function(_,v) storage.data=save.copy(v);return true end
storage.load=function() return storage.data end
assert(save.store(p,storage))
local loaded=save.load(storage)
assert(loaded.version==2 and loaded.meta.total_run_seconds==3600 and loaded.meta.best_run_seconds==3600)
assert(loaded.meta.long_runs==1 and loaded.meta.deepest_room==8)
local legacy=save.normalize({version=1,meta={total_runs=2,total_xp=120},evolution={}})
assert(legacy.version==2 and legacy.meta.total_run_seconds==0 and legacy.meta.deepest_room==1)
local completed=save.defaults()
assert(not save.record_run(completed,1799,4) and completed.meta.long_runs==0)
assert(save.record_run(completed,1800,6) and completed.meta.long_runs==1)
assert(save.record_run(completed,3600,8) and completed.meta.long_runs==2)
assert(completed.meta.best_run_seconds==3600 and completed.meta.deepest_room==8)
local short=dungeon.long_run_scale(250,10)
local long=dungeon.long_run_scale(1000,20)
assert(long.hp>=short.hp and long.reward>=short.reward and long.damage>=short.damage)
print("OK: 40k route-room samples, guaranteed legendary drops, v2 duration round-trip and legacy migration")
