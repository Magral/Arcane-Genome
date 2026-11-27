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
assert(quests.record(q,"relics",100)==true and q.progress.relics==2)
local reward,status=quests.claim(q)
assert(status=="next_stage" and reward.prism==3 and q.stage==2)
quests.record(q,"bosses",1)
assert(quests.ready(q))
local final,done=quests.claim(q)
assert(done=="completed" and final.lab_points==2 and q.completed.archivist)
assert(select(2,quests.claim(q))=="not_ready")
local normalized_quest=quests.new({active="archivist",branch="relic_hunt",stage=1,progress={relics=9999999},completed={scout=true}})
assert(normalized_quest.progress.relics==1000000 and normalized_quest.completed.scout)
local already_paid=quests.new({active="archivist",branch="relic_hunt",stage=1,progress={relics=2},claimed={relic_hunt=true}})
assert(select(2,quests.claim(already_paid))=="already_claimed")
assert(not quests.record(normalized_quest,"unknown",100) and not quests.record(normalized_quest,"relics",-10))
local invalid_quest=quests.new({active="unknown",stage=2,progress="corrupt"})
assert(invalid_quest.active==nil and invalid_quest.stage==0)
local scout=quests.new()
assert(quests.accept(scout,"scout","predator"))
quests.record(scout,"kills",19);assert(not quests.ready(scout))
quests.record(scout,"kills",1);assert(quests.ready(scout))
local scout_reward,scout_status=quests.claim(scout)
assert(scout_status=="next_stage" and scout_reward.cinder==5)
quests.record(scout,"rooms",12);assert(quests.ready(scout))
local scout_final,scout_done=quests.claim(scout)
assert(scout_done=="completed" and scout_final.prism==4 and scout.completed.scout)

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
local normalized_contracts=contracts.normalize(c1)
assert(#normalized_contracts==3 and normalized_contracts.claimed[c1[1].id])
assert(normalized_contracts.progress[c1[1].id]==target)
local all_contracts=contracts.generate(20261128,99)
assert(#all_contracts==6)
for i,c in ipairs(all_contracts) do
 for j=i+1,#all_contracts do assert(c.id~=all_contracts[j].id) end
 local key,goal=next(c.goal)
 contracts.record(all_contracts,key,goal*2)
 assert(all_contracts.progress[c.id]==goal and contracts.ready(all_contracts,c))
 local claimed=assert(contracts.claim(all_contracts,c.id))
 assert(claimed.xp and all_contracts.claimed[c.id])
end
assert(#contracts.generate(9,-2)==0)
local bad_contracts=contracts.normalize({claimed="bad",progress={x=-4}, {id="not_a_contract"}})
assert(#bad_contracts==0 and bad_contracts.progress.x==0)

-- Difficulty unlocks and scaling remain bounded and monotonic.
local meta={best_level=8,boss_kills=10,deepest_room=8}
assert(modes.unlocked(meta,"hard") and modes.unlocked(meta,"nightmare") and modes.unlocked(meta,"endless"))
local normal=modes.scale("normal",0)
local hard=modes.scale("hard",0)
local endless=modes.scale("endless",1000)
assert(hard.hp>normal.hp and hard.damage>normal.damage and hard.reward>normal.reward)
assert(endless.hp<=5 and endless.damage<=3 and endless.reward<=3)
local previous={hp=0,damage=0,reward=0}
for depth=0,1000 do
 local value=modes.scale("endless",depth)
 assert(value.hp>=previous.hp and value.damage>=previous.damage and value.reward>=previous.reward)
 assert(value.hp<=5 and value.damage<=3 and value.reward<=3)
 previous=value
end

-- Endless route continues beyond the original finite route while preserving branch choice.
local route=dungeon.generate(901,2);route.endless=true
local next_index,ok=dungeon.advance(route,2,1)
assert(ok and next_index==3 and #route==3 and route[3].id==route[2].branches[1])
local marathon=dungeon.generate(777,8);marathon.endless=true
local previous
for index=1,100 do
 if index>1 then
  local choice=(index%2)+1
  local next_room,advanced=dungeon.advance(marathon,index-1,choice)
  assert(advanced and next_room==index)
  assert(marathon[index].id==marathon[index-1].branches[choice])
 end
 assert(marathon[index] and marathon[index].layout and marathon[index].seed)
 previous=marathon[index].id
end
assert(#marathon==100)
local marathon_copy=dungeon.generate(777,8);marathon_copy.endless=true
for index=2,100 do
 local choice=(index%2)+1
 local next_room,advanced=dungeon.advance(marathon_copy,index-1,choice)
 assert(advanced and next_room==index)
 assert(marathon_copy[index].id==marathon[index].id and marathon_copy[index].seed==marathon[index].seed)
end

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
local all_sets=evolution.new()
for _,id in ipairs({"ash_crown","ember_soul","frost_lens","glacial_heart","storm_quill","storm_circuit"}) do assert(evolution.add_item(all_sets,catalog[id])) end
local all_bonus=evolution.item_stats(all_sets)
local set_flags=evolution.set_bonuses(all_sets)
assert(set_flags.pyre and set_flags.glacial and set_flags.tempest)
assert(all_bonus.damage<1.8 and all_bonus.fire<1.5 and all_bonus.ice<1.5 and all_bonus.lightning<1.5 and all_bonus.chain<=2)

-- Inherited traits grow slowly and stay capped.
local profile=save.defaults()
local earned=select(2,save.record_run(profile,3600,12,{bosses=6}))
assert(earned==1 and profile.meta.legacy.points==1 and profile.meta.legacy.runs==1)
local bonus=legacy.bonuses(profile.meta)
assert(bonus.damage>=1 and bonus.max_hp>=0)
for i=1,20 do save.record_run(profile,3600,20,{bosses=6}) end
assert(profile.meta.legacy.power<=10 and profile.meta.legacy.vitality<=10 and profile.meta.legacy.fortune<=10 and profile.meta.legacy.points==21)
local long_term={legacy=legacy.defaults()}
for i=1,50 do
 local seconds=(i%2==0) and 1200 or 300
 local bosses=(i%2==1) and 3 or 0
 local gained=legacy.complete(long_term,{seconds=seconds,bosses=bosses})
 assert(gained==1 or i>30)
 local l=long_term.legacy
 assert(l.runs==i)
 assert(l.points==math.min(i,30) and l.power<=10 and l.vitality<=10 and l.fortune<=10)
 assert(l.power+l.vitality+l.fortune==l.points)
end
assert(long_term.legacy.points==30)
local short_run={legacy=legacy.defaults()}
for i=1,20 do assert(legacy.complete(short_run,{seconds=1199,bosses=2})==0) end
assert(short_run.legacy.points==0 and short_run.legacy.runs==20)
assert(legacy.normalize(long_term.legacy).runs==50)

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
for _,id in ipairs(ids) do
 local model=boss_visual.model(id);assert(#model.pattern==7 and #model.palette>=5)
 local pixels=0
 for _,line in ipairs(model.pattern) do assert(#line==7);for col=1,#line do local symbol=line:sub(col,col);local code=symbol=="." and 0 or tonumber(symbol);assert(code and code>=0 and code<=5);if code>0 then pixels=pixels+1 end end end
 assert(pixels>=15 and pixels<=40)
 for _,color in ipairs(model.palette) do for _,channel in ipairs(color) do assert(channel>=0 and channel<=1) end end
end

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
