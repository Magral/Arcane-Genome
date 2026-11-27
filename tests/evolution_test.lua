local evolution=require "game.evolution"
local loot=require "game.loot"
local state=evolution.new()
evolution.add_materials(state,{cinder=12,frost=8,storm=8,prism=2})
assert(evolution.craft(state,"emberheart"))
assert(evolution.craft(state,"glacier"))
assert(evolution.craft(state,"tempest"))
assert(evolution.craft(state,"prismatic"))
local before=state.materials.cinder
local ok,reason=evolution.craft(state,"emberheart")
assert(not ok and reason=="missing_materials" and state.materials.cinder==before,"Crafting failure must not consume resources")
local cross=evolution.crossbreed(state,"emberheart","glacier")
assert(cross=="thermal_heart" and state.genes.emberheart==0 and state.genes.glacier==0)
assert(evolution.crossbreed(state,"emberheart","emberheart")==nil)
assert(evolution.evolve_spell(state,"fire","inferno"))
assert(not evolution.evolve_spell(state,"fire","invalid"))
local stats=evolution.branch_stats("ice","permafrost")
assert(stats and stats.damage==1.2 and stats.slow==1.5)
local owned={emberheart=true,glacier=true,tempest=true,prismatic=true}
local synergies=evolution.activate_synergies(state,owned)
assert(#synergies==4,"All pair and triad synergies should activate")
local item=evolution.roll_item(12,0)
assert(item==nil or item.rarity=="rare" or item.rarity=="epic" or item.rarity=="legendary")
assert(evolution.add_item(state,{id="test_relic",damage=0.1,fire=0.2}))
local item_stats=evolution.item_stats(state)
assert(item_stats.damage>1 and item_stats.fire>1)
local totals={rare=0,epic=0,legendary=0}
for seed=1,50000 do
 local drop=evolution.roll_item(seed,0)
 if drop then totals[drop.rarity]=totals[drop.rarity]+1 end
end
assert(totals.rare>0 and totals.epic>0 and totals.legendary>0)
assert(totals.rare>totals.epic and totals.epic>totals.legendary,"Rarity tiers must be ordered by frequency")
local material_counts={cinder=0,frost=0,storm=0,prism=0}
for seed=1,30000 do
 local drop=evolution.drop_materials(seed,"elite")
 for kind,count in pairs(drop) do material_counts[kind]=material_counts[kind]+count end
end
assert(material_counts.cinder>0 and material_counts.frost>0 and material_counts.storm>0 and material_counts.prism>0)
local rare_xp=0
for seed=1,20000 do local d=loot.drop(seed,"elite",0);assert(d.xp==8);rare_xp=rare_xp+d.xp end
assert(rare_xp==160000,"Elite XP reward must remain stable")
print("OK: crafting, crossbreeding, synergies, spell branches, relics and 105000 seeded balance samples")
