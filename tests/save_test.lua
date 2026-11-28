local save=require "game.save"
local profile_persistence=require "game.profile_persistence"
local evolution=require "game.evolution"
local memory=nil
local storage={
 save=function(name,data) assert(name=="arcane_genome_profile");memory=save.copy(data);return true end,
 load=function(name) assert(name=="arcane_genome_profile");return memory end
}
local fresh,status=save.load(storage)
assert(status=="new_profile" and fresh.meta.total_runs==0)
fresh.meta.total_runs=7
fresh.meta.total_xp=99
fresh.meta.lab_points=0
assert(save.award_meta_xp(fresh,1)==1 and fresh.meta.lab_points==1)
fresh.meta.total_xp=1250
fresh.meta.total_kills=93
fresh.meta.best_level=18
fresh.meta.lab_points=12
fresh.meta.research={power=3,vitality=2,fortune=1}
evolution.add_materials(fresh.evolution,{cinder=22,frost=17,storm=13,prism=4})
fresh.evolution.genes.emberheart=2
fresh.evolution.genes.astral_genesis=1
fresh.evolution.branches.fire="inferno"
evolution.add_item(fresh.evolution,{id="genesis_core",name="Ядро генезиса",rarity="legendary",level=3,hp=20,damage=0.2})
assert(save.store(fresh,storage))
local loaded,result=save.load(storage)
assert(result=="loaded")
assert(loaded.meta.total_runs==7 and loaded.meta.total_xp==1250 and loaded.meta.best_level==18)
assert(loaded.meta.research.power==3 and loaded.meta.research.vitality==2)
assert(loaded.evolution.materials.prism==4 and loaded.evolution.genes.astral_genesis==1)
assert(loaded.evolution.branches.fire=="inferno")
assert(loaded.evolution.items[1].id=="genesis_core" and loaded.evolution.items[1].level==3)
local migrated=save.normalize({version=1,meta={total_runs=4,total_xp=900,boss_kills=2,biomes_seen={ashen=true}},evolution={items={{id="ember_soul",rarity="legendary",level=2,generation=2,burn=1.3,effect="burn",effect_name="Первопламя"}}}})
assert(migrated.version==2 and migrated.meta.total_runs==4 and migrated.meta.boss_kills==2)
assert(migrated.meta.biomes_seen.ashen and migrated.evolution.items[1].generation==2)
assert(migrated.evolution.items[1].burn==1.3 and migrated.evolution.items[1].effect=="burn")
local bad=save.normalize({version=999,meta={total_xp=-1,total_runs=1e20,best_level=12},evolution={materials={cinder=-4,frost=9e9,storm=3,prism=2},genes={bad=-1,glacier=3},items={{id="safe",level=99},{id=4}}}})
assert(bad.meta.total_runs==0 and bad.meta.best_level==12 and bad.meta.total_xp==0)
assert(bad.evolution.materials.cinder==0 and bad.evolution.materials.frost==0 and bad.evolution.materials.storm==3)
assert(bad.evolution.genes.bad==nil and bad.evolution.genes.glacier==3)
assert(#bad.evolution.items==1 and bad.evolution.items[1].level==1)
local failed={save=function() error("disk full") end}
local ok=save.store(fresh,failed)
assert(not ok,"Save failure must be reported without crashing")

-- Non-finite and malformed run inputs must never poison persistent progression.
local edge=save.defaults()
local qualifies,earned=save.record_run(edge,0/0,math.huge,{bosses=math.huge})
assert(not qualifies and earned==0)
assert(edge.meta.best_run_seconds==0 and edge.meta.deepest_room==1)
assert(edge.meta.legacy.runs==1 and edge.meta.legacy.points==0)
assert(save.award_meta_xp(edge,0/0)==0 and edge.meta.total_xp==0)
assert(save.award_meta_xp(edge,math.huge)==0 and edge.meta.total_xp==0)
local negative=save.defaults()
save.record_run(negative,-500,-20,{bosses=-3})
assert(negative.meta.best_run_seconds==0 and negative.meta.deepest_room==1)
assert(negative.meta.legacy.points==0)
print("OK: profile round-trip, validation, corruption guards, non-finite progression inputs and storage failures")

-- Runtime persistence commits must be transactional: failed writes cannot consume pending kills.
local runtime_profile=save.defaults()
runtime_profile.meta.total_kills=11
local runtime_evolution={materials={cinder=8},genes={emberheart=2}}
local runtime_quests={active="archivist",stage=1,progress={relics=2}}
local runtime_contracts={list={{id="exterminator"}},claimed={exterminator=true}}
local failed_storage={save=function() return false,"disk full" end}
local committed,commit_error=profile_persistence.commit(runtime_profile,runtime_evolution,runtime_quests,runtime_contracts,4,7,failed_storage)
assert(not committed and commit_error=="disk full")
assert(runtime_profile.meta.total_kills==11 and runtime_profile.meta.best_level==1)
assert(runtime_profile.evolution.genes.emberheart==nil and runtime_profile.quests.active==nil)
local persisted
local working_storage={save=function(name,data) assert(name=="arcane_genome_profile");persisted=save.copy(data);return true end}
assert(profile_persistence.commit(runtime_profile,runtime_evolution,runtime_quests,runtime_contracts,4,7,working_storage))
assert(runtime_profile.meta.total_kills==15 and runtime_profile.meta.best_level==7)
assert(runtime_profile.evolution.genes.emberheart==2 and runtime_profile.quests.active=="archivist")
assert(persisted.meta.total_kills==15 and persisted.meta.best_level==7)
local still_safe=save.defaults()
local throwing_storage={save=function() error("I/O failure") end}
local threw_ok=profile_persistence.commit(still_safe,{}, {},{},9,4,throwing_storage)
assert(not threw_ok and still_safe.meta.total_kills==0)
local unreadable,load_status=save.load({load=function() error("corrupt profile") end})
assert(load_status=="load_failed" and unreadable.version==2)
local unavailable,storage_status=save.load({})
assert(storage_status=="storage_unavailable" and unavailable.version==2)
local invalid_profile,invalid_status=save.load({load=function() return "broken-data" end})
assert(invalid_status=="invalid_profile_data" and invalid_profile.version==2)
local future_profile,future_status=save.load({load=function() return {version=3,meta={total_xp=500}} end})
assert(future_status=="unsupported_profile_version" and future_profile.version==2)
print("OK: transactional runtime saves preserve pending progress after storage failures")
