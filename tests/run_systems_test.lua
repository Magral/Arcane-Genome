local quests=require "game.quests"
local contracts=require "game.contracts"
local modes=require "game.run_mode"
local legacy=require "game.legacy"
local evolution=require "game.evolution"
local save=require "game.save"
local dungeon=require "game.dungeon"
local boss_visual=require "game.boss_visual"

-- Branching NPC quest chains: branch, counters, staged rewards and completion.
local q=quests.new()
local offer=assert(quests.offer(q,"archivist"))
assert(#offer.branches==2)
assert(quests.accept(q,"archivist","relic_hunt"))
assert(not quests.ready(q))
quests.record(q,"relics",2)
assert(quests.ready(q))
local reward,status=quests.claim(q)
assert(status=="next_stage" and reward.prism==3 and q.stage==2)
quests.record(q,"bosses",1)
assert(quests.ready(q))
local final,done=quests.claim(q)
assert(done=="completed" and final.lab_points==2 and q.completed.archivist)

-- Contracts have deterministic selections, bounded progress and one-time claims.
local c1=contracts.generate(12345,3)
local c2=contracts.generate(12345,3)
for i=1,3 do assert(c1[i].id==c2[i].id) end
local target=0
for _,n in pairs(c1[1].goal) do target=n end
assert(not contracts.ready(c1,c1[1]))
contracts.record(c1,(function() for k in pairs(c1[1].goal) do return k end end)(),target-1)
assert(not contracts.ready(c1,c1[1]))
contracts.record(c1,(function() for k in pairs(c1[1].goal) do return k end end)(),1)
assert(contracts.ready(c1,c1[1]))
local prize=assert(contracts.claim(c1,c1[1].id))
assert(prize.xp and c1.claimed[c1[1].id])
assert(select(2,contracts.claim(c1,c1[1].id))=="claimed")

-- Difficulty unlocks and scaling remain bounded and monotonic.
local meta={best_level=8,boss_kills=10,deepest_room=8}
assert(modes.unlocked(meta,"hard") and modes.unlocked(meta,"nightmare") and modes.unlocked(meta,"endless"))
local normal=modes.scale("normal",0)
local hard=modes.scale("hard",0)
local endless=modes.scale("endless",1000)
assert(hard.hp>normal.hp and hard.damage>normal.damage and hard.reward>normal.reward)
assert(endless.hp<=5 and endless.damage<=3 and endless.reward<=3)

-- Endless route continues beyond the original finite route while preserving branch choice.
local route=dungeon.generate(901,2);route.endless=true
local next_index,ok=dungeon.advance(route,2,1)
assert(ok and next_index==3 and #route==3 and route[3].id==route[2].branches[1])

-- Three two-piece equipment sets add their bonuses only when both pieces are owned.
local e=evolution.new()
local catalog={}
for _,item in ipairs(evolution.item_catalog()) do catalog[item.id]=item end
evolution.add_item(e,catalog.ash_crown);evolution.add_item(e,catalog.ember_soul)
local sets=evolution.set_bonuses(e)
assert(sets.pyre and not sets.glacial and not sets.tempest)
local stats=evolution.item_stats(e)
local single=evolution.new();evolution.add_item(single,catalog.ash_crown)
assert(stats.damage>evolution.item_stats(single).damage and stats.fire>evolution.item_stats(single).fire)

-- Inherited traits grow slowly and stay capped.
local profile=save.defaults()
local earned=select(2,save.record_run(profile,3600,12,{bosses=6}))
assert(earned==3 and profile.meta.legacy.points==3 and profile.meta.legacy.runs==1)
local bonus=legacy.bonuses(profile.meta)
assert(bonus.damage>=1 and bonus.max_hp>=0)
for i=1,20 do save.record_run(profile,3600,20,{bosses=6}) end
assert(profile.meta.legacy.power<=10 and profile.meta.legacy.vitality<=10 and profile.meta.legacy.fortune<=10 and profile.meta.legacy.points<=30)

-- Boss silhouettes have distinct data-driven shapes and deterministic animation poses.
local ids={"regrowth","inferno","frost","storm"}
local seen={}
for _,id in ipairs(ids) do
 local model=boss_visual.model(id);assert(model.parts>=5 and model.body and model.scale>1)
 seen[model.body]=true
 local pose=boss_visual.pose(id,1.25,2)
 assert(pose.scale>model.scale and pose.phase==2)
end
local count=0;for _ in pairs(seen) do count=count+1 end
assert(count==4)

-- Profile remains v2 and retains all new progression data after normalization.
profile.quests=q
profile.contracts={list=c1}
profile.meta.selected_difficulty="endless"
local normalized=save.normalize(profile)
assert(normalized.version==2 and normalized.quests.completed.archivist)
assert(normalized.contracts.list[1].id==c1[1].id and normalized.contracts.list.claimed[c1[1].id] and normalized.meta.selected_difficulty=="endless")
assert(normalized.meta.legacy.points==profile.meta.legacy.points)
local storage={}
storage.save=function(_,data) storage.data=save.copy(data);return true end
storage.load=function() return storage.data end
assert(save.store(profile,storage))
local restored,status=save.load(storage)
assert(status=="loaded" and restored.version==2)
assert(restored.quests.completed.archivist and restored.contracts.list[1].id==c1[1].id)
assert(restored.meta.legacy.points==profile.meta.legacy.points and restored.meta.selected_difficulty=="endless")
local legacy_profile=save.normalize({version=1,meta={total_runs=3,total_xp=100},evolution={}})
assert(legacy_profile.version==2 and legacy_profile.meta.legacy.points==0)
print("OK: NPC quest branches, contracts, difficulty, endless route, equipment sets, inheritance, boss models and v2 persistence")
