local evolution=require "game.evolution"
local loot=require "game.loot"
local state=evolution.new()
assert(evolution.material_info("cinder").rarity=="common")
assert(evolution.material_info("frost").rarity=="common")
assert(evolution.material_info("storm").rarity=="uncommon")
assert(evolution.material_info("prism").rarity=="rare")
evolution.add_materials(state,{cinder=12,frost=11,storm=9,prism=2})
assert(evolution.craft(state,"emberheart"))
assert(evolution.craft(state,"glacier"))
assert(evolution.craft(state,"tempest"))
assert(evolution.craft(state,"prismatic"))
local before=state.materials.cinder
local ok,reason=evolution.craft(state,"emberheart")
assert(not ok and reason=="missing_materials" and state.materials.cinder==before,"Failed craft must not consume resources")
assert(evolution.crossbreed(state,"emberheart","glacier")=="thermal_heart")
assert(state.genes.emberheart==0 and state.genes.glacier==0)
assert(evolution.crossbreed(state,"emberheart","emberheart")==nil)
local pairings={
 {"emberheart","prismatic","phoenix_prism"},
 {"emberheart","tempest","wildfire_storm"},
 {"glacier","prismatic","crystal_aegis"},
 {"glacier","tempest","thunderfrost"},
 {"prismatic","tempest","arcane_conduit"}}
for _,pair in ipairs(pairings) do
 local isolated=evolution.new()
 isolated.genes[pair[1]]=1;isolated.genes[pair[2]]=1
 assert(evolution.crossbreed(isolated,pair[1],pair[2])==pair[3],"Every gene pair must have a deterministic hybrid")
 assert(isolated.genes[pair[3]]==1)
end
assert(evolution.evolve_spell(state,"fire","inferno"))
assert(not evolution.evolve_spell(state,"fire","invalid"))
local branch=evolution.branch_stats("ice","permafrost")
assert(branch and branch.damage==1.2 and branch.slow==1.5)
local owned={emberheart=true,glacier=true,tempest=true,prismatic=true}
assert(#evolution.activate_synergies(state,owned)==4,"Base pair and triad synergies should activate")
local hybrid_cases={
 {{thermal_heart=true,tempest=true},"magma_storm"},
 {{crystal_aegis=true,thunderfrost=true},"polar_circuit"},
 {{phoenix_prism=true,arcane_conduit=true},"genesis_loop"}}
for _,case in ipairs(hybrid_cases) do
 local hybrid_synergies=evolution.activate_synergies(state,case[1])
 assert(#hybrid_synergies==1 and hybrid_synergies[1].id==case[2],"Hybrid gene synergy should activate")
end
local item=evolution.roll_item(12,0)
assert(item==nil or item.rarity=="rare" or item.rarity=="epic" or item.rarity=="legendary")
assert(evolution.add_item(state,{id="test_relic",damage=0.1,fire=0.2}))
local item_stats=evolution.item_stats(state)
assert(item_stats.damage>1 and item_stats.fire>1)
state.genes.emberheart=1
local unique_state=evolution.new()
for _,id in ipairs({"ember_soul","glacial_heart","storm_circuit","void_anchor","world_seed"}) do
 local relic=evolution.item_info(id)
 assert(relic and relic.rarity=="legendary","Every new relic must be legendary and discoverable")
 assert(evolution.add_item(unique_state,relic))
end
local unique_stats=evolution.item_stats(unique_state)
assert(unique_stats.burn>=1.15 and unique_stats.slow>=1.15)
assert(unique_stats.chain==1 and unique_stats.ward>=0.12 and unique_stats.genesis>=1.15)
assert(unique_stats.damage>1.5 and unique_stats.hp>=50,"Relic combination must stay inside the designed power band")
local gene_stats=evolution.gene_stats(state)
assert(gene_stats.damage>1 and gene_stats.fire>1,"Owned genes must provide their displayed combat bonuses")
local deterministic_a=evolution.roll_item(1234,0)
local deterministic_b=evolution.roll_item(1234,0)
assert((deterministic_a==nil and deterministic_b==nil) or (deterministic_a and deterministic_b and deterministic_a.id==deterministic_b.id),"Relic generation must be deterministic")
local totals={rare=0,epic=0,legendary=0}
local lucky_totals={rare=0,epic=0,legendary=0}
for seed=1,50000 do
 local drop=evolution.roll_item(seed,0)
 if drop then totals[drop.rarity]=totals[drop.rarity]+1 end
 local lucky=evolution.roll_item(seed,5)
 if lucky then lucky_totals[lucky.rarity]=lucky_totals[lucky.rarity]+1 end
end
assert(lucky_totals.rare>totals.rare and lucky_totals.epic>totals.epic and lucky_totals.legendary>totals.legendary,"Fortune must improve every relic rarity frequency")
local capped=evolution.roll_item(987,99)
local maxed=evolution.roll_item(987,5)
assert((capped==nil and maxed==nil) or (capped and maxed and capped.id==maxed.id),"Fortune must clamp to the designed maximum")
assert(totals.rare>totals.epic and totals.epic>totals.legendary,"Rarity frequencies must descend")
assert(totals.rare>9000 and totals.rare<16000,"Rare relic rate outside balance envelope")
assert(totals.epic>2500 and totals.epic<5000,"Epic relic rate outside balance envelope")
assert(totals.legendary>300 and totals.legendary<900,"Legendary relic rate outside balance envelope")
local material_counts={cinder=0,frost=0,storm=0,prism=0}
for seed=1,30000 do
 local drop=evolution.drop_materials(seed,"elite")
 for kind,count in pairs(drop) do material_counts[kind]=material_counts[kind]+count end
end
assert(material_counts.cinder>15000 and material_counts.frost>15000 and material_counts.storm>15000)
assert(material_counts.prism>4500 and material_counts.prism<7500,"Elite prism chance should be near 20%")
local boss_materials=evolution.drop_materials(12345,"boss")
assert(boss_materials.cinder+boss_materials.frost+boss_materials.storm==4,"Boss must award four elemental materials")
local boss_items={rare=0,epic=0,legendary=0,none=0}
for seed=1,10000 do
 local drop=loot.drop(seed,"boss",0)
 assert(drop.xp==24 and drop.materials.cinder+drop.materials.frost+drop.materials.storm==4,"Boss reward must include XP and guaranteed materials")
 if drop.item then boss_items[drop.item.rarity]=boss_items[drop.item.rarity]+1 else boss_items.none=boss_items.none+1 end
end
assert(boss_items.legendary>1200 and boss_items.legendary<1800,"Boss legendary chance must stay near 15%")
assert(boss_items.epic>2600 and boss_items.epic<3400 and boss_items.rare>2600 and boss_items.rare<3400)
assert(boss_items.none>2000 and boss_items.none<3000)
local boss_prisms=0
for seed=1,10000 do if evolution.drop_materials(seed,"boss").prism>0 then boss_prisms=boss_prisms+1 end end
assert(boss_prisms>5800 and boss_prisms<7200,"Boss prism chance must remain near 65%")
local rare_xp=0
for seed=1,20000 do local d=loot.drop(seed,"elite",0);assert(d.xp==8);rare_xp=rare_xp+d.xp end
assert(rare_xp==160000,"Elite XP reward must remain stable")
local common=loot.drop(123,"wisp",0)
assert(common.xp==3 and type(common.materials)=="table")
local material_drop_count=0
for seed=1,50000 do
 local drop=loot.drop(seed,"wisp",0)
 if drop.materials.cinder+drop.materials.frost+drop.materials.storm+drop.materials.prism>0 then material_drop_count=material_drop_count+1 end
end
assert(material_drop_count>7500 and material_drop_count<10500,"Common enemy material drop rate should remain near 18%")
print("OK: crafting, second-generation relic effects, crossbreeds, synergies, rarity and 240000 seeded balance samples")
