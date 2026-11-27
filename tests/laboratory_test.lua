local evolution=require "game.evolution"
local lab=require "game.laboratory"
local profile={meta={lab_points=30,research={power=0,vitality=0,fortune=0}}}
assert(lab.research(profile,"power") and profile.meta.research.power==1 and profile.meta.lab_points==28)
assert(lab.research(profile,"vitality") and profile.meta.research.vitality==1)
assert(lab.research(profile,"fortune") and profile.meta.research.fortune==1 and profile.meta.lab_points==23)
local effects=lab.research_effects(profile)
assert(effects.damage==1.04 and effects.max_hp==5 and effects.loot_bonus==0.2)
local fortune_cost=lab.research(profile,"fortune")
assert(fortune_cost and profile.meta.research.fortune==2)
assert(lab.research_cost(profile,"fortune")==7)
profile.meta.lab_points=100
for _=1,3 do assert(lab.research(profile,"fortune")) end
local capped,cap_reason=lab.research(profile,"fortune")
assert(not capped and cap_reason=="max_level" and profile.meta.research.fortune==5)
assert(lab.research_cost(profile,"fortune")==nil)
local state=evolution.new()
local base_card=lab.gene_card("emberheart",2)
assert(base_card and base_card.generation==0 and base_card.count==2 and base_card.stats.fire==0.12)
state.genes.emberheart=1
state.genes.glacier=1
local partners=lab.compatible_partners(state,"emberheart")
assert(#partners==1 and partners[1].id=="glacier" and partners[1].result=="thermal_heart")
local no_partners=lab.compatible_partners(state,"tempest_aegis")
assert(#no_partners==0)
evolution.add_materials(state,{cinder=100,frost=100,storm=100,prism=20})
local first=lab.tree()
assert(#first==13,"Tree must expose four recipes, six first-generation and three second-generation hybrids")
local tree2=0
for _,entry in ipairs(first) do if entry.generation==2 then tree2=tree2+1 end end
assert(tree2==3,"Second generation branches must be visible")
local pairs={{"emberheart","glacier","thermal_heart"},{"prismatic","tempest","arcane_conduit"}}
for _,p in ipairs(pairs) do state.genes[p[1]]=1;state.genes[p[2]]=1;assert(lab.crossbreed(state,p[1],p[2])==p[3]) end
state.genes.thermal_heart=1
state.genes.arcane_conduit=1
assert(lab.crossbreed(state,"thermal_heart","arcane_conduit")=="astral_genesis")
assert(evolution.gene_generation("astral_genesis")==2)
local relic={id="genesis_core",name="Ядро генезиса",rarity="legendary",damage=0.2,hp=20,level=1}
assert(evolution.add_item(state,relic))
local base=evolution.item_stats(state)
local preview=lab.relic_preview(state,1)
assert(preview and preview.next_level==2 and preview.after.damage>preview.before.damage)
assert(state.items[1].level==1,"Preview must not mutate the relic")
local cost=lab.relic_upgrade_cost(state,1)
assert(cost.cinder==3 and cost.frost==3 and cost.storm==1 and cost.prism==0)
assert(lab.upgrade_relic(state,1))
assert(state.items[1].level==2)
local improved=evolution.item_stats(state)
assert(improved.damage>base.damage and improved.hp>base.hp)
for _=1,3 do assert(lab.upgrade_relic(state,1)) end
local maxed,reason=lab.upgrade_relic(state,1)
assert(not maxed and reason=="max_level")
local count=#state.items
local ok,gain=lab.salvage_relic(state,1)
assert(ok and #state.items==count-1 and gain.prism==1)
local gene_bonuses=evolution.gene_stats(state)
assert(gene_bonuses.damage>=1 and gene_bonuses.hp>=0)
local summary=lab.summary(state)
assert(summary.unique_genes>=1 and summary.relics==0)
local synergy=evolution.activate_synergies(state,{astral_genesis=true,aurora_phoenix=true})
assert(#synergy==1 and synergy[1].id=="eclipse_crown")
local final_synergy=evolution.activate_synergies(state,{tempest_aegis=true,astral_genesis=true})
assert(#final_synergy==1 and final_synergy[1].id=="world_seed")
print("OK: interactive gene cards/parents, synergy details, relic previews, three research branches and generation-two breeding")
