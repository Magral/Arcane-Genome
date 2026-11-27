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
 for _,r in ipairs(evolution.recipe_list()) do rows[#rows+1]={generation=0,result=r.result,parents={r.a,r.b}} end
 for _,r in ipairs(evolution.crossbreed_recipes()) do rows[#rows+1]={generation=r.generation or 1,result=r.result,parents={r.a,r.b}} end
 return rows
end
function M.gene_card(id,owned_count)
 local info=evolution.gene_info(id)
 if not info then return nil end
 return {id=id,name=info.name,element=info.element,description=info.description,generation=evolution.gene_generation(id),count=owned_count or 0,stats={damage=info.damage or 0,rate=info.rate or 0,hp=info.hp or 0,fire=info.fire or 0,ice=info.ice or 0,lightning=info.lightning or 0}}
end
function M.compatible_partners(state,parent)
 local out={}
 for _,r in ipairs(evolution.crossbreed_recipes()) do
  local candidate=nil
  if r.a==parent then candidate=r.b elseif r.b==parent then candidate=r.a end
  if candidate and (state.genes[candidate] or 0)>0 then
   out[#out+1]={id=candidate,result=r.result,generation=r.generation}
  end
 end
 table.sort(out,function(a,b) return a.id<b.id end)
 return out
end
function M.synergy_cards(state)
 local active=M.synergy_list(state)
 local out={}
 for _,s in ipairs(active) do
  local info=evolution.synergy_info(s.id)
  out[#out+1]={id=s.id,name=s.name,description=info and info.description or "",stats=s}
 end
 return out
end
function M.relic_preview(state,index)
 return evolution.item_upgrade_preview(state,index)
end
function M.crossbreed(state,a,b)
 return evolution.crossbreed(state,a,b)
end
function M.relic_upgrade_cost(state,index)
 local item=state.items[index]
 if not item then return nil,"unknown_relic" end
 local level=item.level or 1
 if level>=5 then return nil,"max_level" end
 return {cinder=2+level,frost=2+level,storm=level,prism=level>=3 and 1 or 0}
end
function M.upgrade_relic(state,index)
 local item=state.items[index]
 if not item then return false,"unknown_relic" end
 local level=item.level or 1
 if level>=5 then return false,"max_level" end
 local cost=M.relic_upgrade_cost(state,index)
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
function M.research_cost(profile,id)
 local meta=profile.meta
 meta.research=meta.research or {}
 local level=meta.research[id] or 0
 if level>=5 then return nil,"max_level" end
 local costs={power=2+level,vitality=2+level,fortune=3+level*2}
 local cost=costs[id]
 if not cost then return nil,"unknown_research" end
 return cost
end
function M.research(profile,id)
 local meta=profile.meta
 meta.research=meta.research or {}
 local level=meta.research[id] or 0
 if level>=5 then return false,"max_level" end
 local cost,reason=M.research_cost(profile,id)
 if not cost then return false,reason end
 if (meta.lab_points or 0)<cost then return false,"missing_points" end
 meta.lab_points=meta.lab_points-cost
 meta.research[id]=level+1
 return true,level+1
end
function M.research_effects(profile)
 local research=profile.meta.research or {}
 return {damage=1+(research.power or 0)*0.04,max_hp=(research.vitality or 0)*5,loot_bonus=(research.fortune or 0)*0.2}
end
function M.summary(state)
 local owned,genes=0,0
 for _,count in pairs(state.genes) do if count>0 then owned=owned+1;genes=genes+count end end
 return {unique_genes=owned,total_genes=genes,relics=#state.items,synergies=#M.synergy_list(state),materials=state.materials}
end
return M
