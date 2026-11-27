-- Генетическая эволюция: ресурсы, скрещивание, синергии, ветви чар и реликвии.
local M={}
local resource_types={"cinder","frost","storm","prism"}
local resource_info={cinder={name="Пепел",rarity="common"},frost={name="Иней",rarity="common"},storm={name="Штормовой осколок",rarity="uncommon"},prism={name="Призма",rarity="rare"}}
local recipes={
 {id="emberheart",a="cinder",b="cinder",cost=4,result="emberheart",name="Сердце пламени"},
 {id="glacier",a="frost",b="frost",cost=4,result="glacier",name="Ледяное ядро"},
 {id="tempest",a="storm",b="storm",cost=4,result="tempest",name="Ядро бури"},
 {id="prismatic",a="cinder",b="frost",cost=3,extra="storm",result="prismatic",name="Призматический ген"}
}
local branches={
 fire={{id="inferno",name="Инферно",damage=1.35,rate=1.12,radius=1.15},{id="soulflame",name="Живое пламя",damage=1.12,rate=1.0,heal=1}},
 ice={{id="permafrost",name="Вечная мерзлота",damage=1.2,slow=1.5,radius=1.25},{id="shatter",name="Раскол",damage=1.45,rate=0.9}},
 lightning={{id="stormweb",name="Грозовая сеть",damage=1.1,jumps=2,rate=1.1},{id="thunderlord",name="Громовержец",damage=1.5,jumps=1,rate=0.9}}
}
local items={
 {id="ash_crown",name="Корона пепла",rarity="rare",damage=0.12,fire=0.2},
 {id="frost_lens",name="Линза вечной зимы",rarity="rare",damage=0.08,ice=0.22},
 {id="storm_quill",name="Перо грозы",rarity="epic",damage=0.15,lightning=0.25,rate=0.08},
 {id="genesis_core",name="Ядро генезиса",rarity="legendary",damage=0.2,hp=20,rate=0.1}
}
local function rng(seed)
 local s=(math.floor(seed)*104729)%2147483647;if s<=0 then s=s+2147483646 end
 return function() s=s*16807%2147483647;return s/2147483647 end
end
function M.new()
 return {materials={cinder=0,frost=0,storm=0,prism=0},genes={},synergies={},branches={},items={},crafted=0}
end
function M.add_materials(state,drop)
 for _,kind in ipairs(resource_types) do state.materials[kind]=state.materials[kind]+math.max(0,(drop and drop[kind]) or 0) end
end
function M.recipe_list() return recipes end
function M.material_info(kind) return resource_info[kind] end
function M.craft(state,id)
 local recipe
 for _,r in ipairs(recipes) do if r.id==id then recipe=r;break end end
 if not recipe then return false,"unknown_recipe" end
 local required=recipe.cost
 if state.materials[recipe.a]<(required or 0) then return false,"missing_materials" end
 if state.materials[recipe.b]<(required or 0) then return false,"missing_materials" end
 if recipe.extra and state.materials[recipe.extra]<1 then return false,"missing_materials" end
 state.materials[recipe.a]=state.materials[recipe.a]-required
 state.materials[recipe.b]=state.materials[recipe.b]-required
 if recipe.extra then state.materials[recipe.extra]=state.materials[recipe.extra]-1 end
 state.genes[recipe.result]=(state.genes[recipe.result] or 0)+1
 state.crafted=state.crafted+1
 return true,recipe.result
end
function M.crossbreed(state,parent_a,parent_b)
 if parent_a==parent_b then return nil,"parents_must_differ" end
 local known={emberheart=true,glacier=true,tempest=true,prismatic=true}
 if not known[parent_a] or not known[parent_b] then return nil,"unknown_gene" end
 local key=parent_a<parent_b and parent_a..":"..parent_b or parent_b..":"..parent_a
 local outcomes={
 ["emberheart:glacier"]="thermal_heart",["emberheart:prismatic"]="phoenix_prism",
 ["emberheart:tempest"]="wildfire_storm",["glacier:prismatic"]="crystal_aegis",
 ["glacier:tempest"]="thunderfrost",["prismatic:tempest"]="arcane_conduit"}
 local result=outcomes[key]
 if not result then return nil,"incompatible" end
 if (state.genes[parent_a] or 0)<1 or (state.genes[parent_b] or 0)<1 then return nil,"missing_parents" end
 state.genes[parent_a]=state.genes[parent_a]-1;state.genes[parent_b]=state.genes[parent_b]-1
 state.genes[result]=(state.genes[result] or 0)+1
 return result
end
function M.activate_synergies(state,owned)
 local active={}
 if owned.emberheart and owned.tempest then active[#active+1]={id="combustion",name="Катализ горения",damage=0.12,fire=0.15} end
 if owned.glacier and owned.prismatic then active[#active+1]={id="absolute_zero",name="Абсолютный ноль",slow=0.2,ice=0.15} end
 if owned.tempest and owned.prismatic then active[#active+1]={id="overload",name="Перегрузка",damage=0.1,jumps=1} end
 if owned.emberheart and owned.glacier and owned.tempest then active[#active+1]={id="trinity",name="Триединство",damage=0.18,rate=0.08} end
 if owned.thermal_heart and owned.tempest then active[#active+1]={id="magma_storm",name="Магмовая буря",damage=0.16,fire=0.12} end
 if owned.crystal_aegis and owned.thunderfrost then active[#active+1]={id="polar_circuit",name="Полярный контур",damage=0.12,ice=0.12,jumps=1} end
 if owned.phoenix_prism and owned.arcane_conduit then active[#active+1]={id="genesis_loop",name="Цикл генезиса",damage=0.2,rate=0.1} end
 state.synergies=active
 return active
end
function M.evolve_spell(state,element,branch_id)
 local list=branches[element];if not list then return false,"unknown_element" end
 local chosen
 for _,b in ipairs(list) do if b.id==branch_id then chosen=b end end
 if not chosen then return false,"unknown_branch" end
 state.branches[element]=branch_id
 return true
end
function M.branch_stats(element,id)
 for _,b in ipairs(branches[element] or {}) do if b.id==id then return b end end
 return nil
end
function M.roll_item(seed,luck)
 local random=rng(seed)
 local roll=random()
 local rarity=roll<0.012+(luck or 0)*0.01 and "legendary" or roll<0.08+(luck or 0)*0.02 and "epic" or roll<0.3+(luck or 0)*0.03 and "rare" or nil
 if not rarity then return nil end
 local pool={}
 for _,item in ipairs(items) do if item.rarity==rarity then pool[#pool+1]=item end end
 if #pool==0 then return nil end
 local source=pool[math.floor(random()*#pool)+1]
 local copy={};for k,v in pairs(source) do copy[k]=v end
 return copy
end
function M.add_item(state,item)
 if not item or not item.id then return false end
 state.items[#state.items+1]=item
 return true
end
function M.item_stats(state)
 local out={damage=1,rate=1,hp=0,fire=1,ice=1,lightning=1}
 for _,item in ipairs(state.items) do
  out.damage=out.damage*(1+(item.damage or 0));out.rate=out.rate*(1+(item.rate or 0));out.hp=out.hp+(item.hp or 0)
  out.fire=out.fire*(1+(item.fire or 0));out.ice=out.ice*(1+(item.ice or 0));out.lightning=out.lightning*(1+(item.lightning or 0))
 end
 return out
end
function M.drop_materials(seed,kind)
 local random=rng(seed);local out={cinder=0,frost=0,storm=0,prism=0}
 local count=kind=="elite" and 2 or kind=="stalker" and 1 or 1
 local element=({"cinder","frost","storm"})[math.floor(random()*3)+1]
 out[element]=count
 if kind=="elite" and random()<0.2 then out.prism=1 end
 return out
end
return M
