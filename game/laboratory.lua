-- Операции генетической лаборатории: поколения гибридов и обработка реликвий.
local evolution=require "game.evolution"
local M={}
local hybrid_recipes={
 {a="thermal_heart",b="arcane_conduit",result="astral_genesis"},
 {a="phoenix_prism",b="thunderfrost",result="aurora_phoenix"},
 {a="wildfire_storm",b="crystal_aegis",result="tempest_aegis"}
}
function M.tree()
 local rows={}
 for _,r in ipairs(evolution.recipe_list()) do rows[#rows+1]={generation=1,result=r.result,parents={r.a,r.b}} end
 for _,r in ipairs(evolution.crossbreed_recipes()) do rows[#rows+1]={generation=r.generation or 1,result=r.result,parents={r.a,r.b}} end
 return rows
end
function M.crossbreed(state,a,b)
 return evolution.crossbreed(state,a,b)
end
function M.upgrade_relic(state,index)
 local item=state.items[index]
 if not item then return false,"unknown_relic" end
 local level=item.level or 1
 if level>=5 then return false,"max_level" end
 local cost={cinder=2+level,frost=2+level,storm=level,prism=level>=3 and 1 or 0}
 for k,v in pairs(cost) do if state.materials[k]<v then return false,"missing_materials" end end
 for k,v in pairs(cost) do state.materials[k]=state.materials[k]-v end
 item.level=level+1
 return true,item.level
end
function M.salvage_relic(state,index)
 local item=state.items[index]
 if not item then return false,"unknown_relic" end
 local returns={rare={cinder=2,frost=1},epic={cinder=3,frost=3,storm=2},legendary={cinder=5,frost=5,storm=4,prism=1}}
 local gain=returns[item.rarity] or returns.rare
 for k,v in pairs(gain) do state.materials[k]=state.materials[k]+v end
 table.remove(state.items,index)
 return true,gain
end
function M.synergy_list(state)
 local owned={}
 for gene,count in pairs(state.genes) do owned[gene]=count>0 end
 return evolution.activate_synergies(state,owned)
end
function M.research(profile,id)
 local meta=profile.meta
 meta.research=meta.research or {}
 local level=meta.research[id] or 0
 if level>=5 then return false,"max_level" end
 local costs={power=2+level,vitality=2+level,fortune=3+level}
 local cost=costs[id]
 if not cost then return false,"unknown_research" end
 if (meta.lab_points or 0)<cost then return false,"missing_points" end
 meta.lab_points=meta.lab_points-cost
 meta.research[id]=level+1
 return true,level+1
end
function M.summary(state)
 local owned,genes=0,0
 for _,count in pairs(state.genes) do if count>0 then owned=owned+1;genes=genes+count end end
 return {unique_genes=owned,total_genes=genes,relics=#state.items,synergies=#M.synergy_list(state),materials=state.materials}
end
return M
