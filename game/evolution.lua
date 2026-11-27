-- Генетическая эволюция: ресурсы, поколения генов, синергии, ветви чар и реликвии.
local M={}
local resource_types={"cinder","frost","storm","prism"}
local resource_info={cinder={name="Пепел",rarity="common"},frost={name="Иней",rarity="common"},storm={name="Штормовой осколок",rarity="uncommon"},prism={name="Призма",rarity="rare"}}
local recipes={
 {id="emberheart",a="cinder",b="cinder",cost=4,result="emberheart",name="Сердце пламени"},
 {id="glacier",a="frost",b="frost",cost=4,result="glacier",name="Ледяное ядро"},
 {id="tempest",a="storm",b="storm",cost=4,result="tempest",name="Ядро бури"},
 {id="prismatic",a="cinder",b="frost",cost=3,extra="storm",result="prismatic",name="Призматический ген"}
}
local hybrids={
 {a="emberheart",b="glacier",result="thermal_heart",generation=1},
 {a="emberheart",b="prismatic",result="phoenix_prism",generation=1},
 {a="emberheart",b="tempest",result="wildfire_storm",generation=1},
 {a="glacier",b="prismatic",result="crystal_aegis",generation=1},
 {a="glacier",b="tempest",result="thunderfrost",generation=1},
 {a="prismatic",b="tempest",result="arcane_conduit",generation=1},
 {a="thermal_heart",b="arcane_conduit",result="astral_genesis",generation=2},
 {a="phoenix_prism",b="thunderfrost",result="aurora_phoenix",generation=2},
 {a="wildfire_storm",b="crystal_aegis",result="tempest_aegis",generation=2}
}
local branches={
 fire={{id="inferno",name="Инферно",damage=1.35,rate=1.12,radius=1.15},{id="soulflame",name="Живое пламя",damage=1.12,rate=1.0,heal=1}},
 ice={{id="permafrost",name="Вечная мерзлота",damage=1.2,slow=1.5,radius=1.25},{id="shatter",name="Раскол",damage=1.45,rate=0.9}},
 lightning={{id="stormweb",name="Грозовая сеть",damage=1.1,jumps=2,rate=1.1},{id="thunderlord",name="Громовержец",damage=1.5,jumps=1,rate=0.9}}
}
local items={
 {id="ash_crown",name="Корона пепла",rarity="rare",damage=0.08,fire=0.12},
 {id="frost_lens",name="Линза вечной зимы",rarity="rare",damage=0.06,ice=0.13},
 {id="storm_quill",name="Перо грозы",rarity="epic",damage=0.10,lightning=0.15,rate=0.05},
 {id="genesis_core",name="Ядро генезиса",rarity="legendary",damage=0.2,hp=20,rate=0.1},
 {id="ember_soul",name="Душа первопламени",rarity="legendary",generation=2,damage=0.10,fire=0.14,burn=1.15,effect="burn",effect_name="Первопламя",description="Горение наносит на 30% больше урона"},
 {id="glacial_heart",name="Сердце ледяного титана",rarity="legendary",generation=2,damage=0.08,ice=0.15,slow=1.15,effect="shatter",effect_name="Хрупкий лёд",description="Замедление усиливается на 25%"},
 {id="storm_circuit",name="Контур громового бога",rarity="legendary",generation=2,damage=0.10,lightning=0.16,chain=1,effect="overload",effect_name="Цепной разряд",description="Две дополнительные цели цепной молнии"},
 {id="void_anchor",name="Якорь пустоты",rarity="legendary",generation=2,damage=0.1,hp=32,ward=0.12,effect="ward",effect_name="Пустотный барьер",description="Снижает получаемый урон на 12%"},
 {id="world_seed",name="Семя мироздания",rarity="legendary",generation=2,damage=0.22,rate=0.12,hp=18,fortune=0.15,genesis=1.15,effect="genesis",effect_name="Живой генезис",description="Усиливает все генетические бонусы на 15%"}
}
local function rng(seed)
 local s=(math.floor(seed)*104729)%2147483647;if s<=0 then s=s+2147483646 end
 return function() s=s*16807%2147483647;return s/2147483647 end
end
local function new_state()
 return {materials={cinder=0,frost=0,storm=0,prism=0},genes={},synergies={},branches={},items={},crafted=0}
end
function M.new() return new_state() end
function M.add_materials(state,drop)
 for _,kind in ipairs(resource_types) do
  local amount=drop and drop[kind] or 0
  if type(amount)=="number" and amount>0 then state.materials[kind]=state.materials[kind]+math.floor(amount) end
 end
end
function M.recipe_list() return recipes end
function M.crossbreed_recipes() return hybrids end
function M.material_info(kind) return resource_info[kind] end
local gene_catalog={
 emberheart={name="Сердце пламени",element="Огонь",description="Усиливает огненный урон и горение",damage=0.06,fire=0.12},
 glacier={name="Ледяное ядро",element="Лёд",description="Усиливает ледяной урон и замедление",damage=0.04,ice=0.14},
 tempest={name="Ядро бури",element="Молния",description="Усиливает молнию и цепные разряды",damage=0.04,lightning=0.14},
 prismatic={name="Призматический ген",element="Аркана",description="Повышает эффективность всех стихий",damage=0.05,rate=0.04},
 thermal_heart={name="Термальное сердце",element="Огонь / лёд",description="Сочетает огонь и лёд в устойчивом ядре",damage=0.12,fire=0.08,ice=0.08},
 phoenix_prism={name="Призма феникса",element="Огонь / аркана",description="Возрождающаяся призматическая энергия",damage=0.13,fire=0.14},
 wildfire_storm={name="Штормовой пожар",element="Огонь / молния",description="Взрывная синергия горения и разрядов",damage=0.16,lightning=0.12},
 crystal_aegis={name="Кристальный эгид",element="Лёд / аркана",description="Защитная кристаллическая оболочка",hp=8,ice=0.16},
 thunderfrost={name="Грозомороз",element="Лёд / молния",description="Замедление с электрическими цепями",damage=0.12,lightning=0.12,ice=0.08},
 arcane_conduit={name="Арканный проводник",element="Аркана / молния",description="Проводит энергию между целями",damage=0.12,rate=0.08},
 astral_genesis={name="Астральный генезис",element="Астрал",description="Гибрид второго поколения: космическая мощь",damage=0.2,rate=0.1,hp=10},
 aurora_phoenix={name="Полярный феникс",element="Огонь / лёд",description="Гибрид второго поколения: циклы жара и холода",damage=0.18,fire=0.12,ice=0.12},
 tempest_aegis={name="Эгида бури",element="Молния / защита",description="Гибрид второго поколения: буря под защитой кристалла",damage=0.16,lightning=0.16,hp=12}
}
local synergy_catalog={
 combustion={name="Катализ горения",description="Огонь и буря: +12% общего урона и +15% огненной силы"},
 absolute_zero={name="Абсолютный ноль",description="Лёд и призма: сильнее замедление и +15% ледяной силы"},
 overload={name="Перегрузка",description="Буря и призма: +10% урона и одна дополнительная цепь"},
 trinity={name="Триединство",description="Три базовые стихии: +18% урона и +8% скорости атак"},
 magma_storm={name="Магмовая буря",description="Термальное сердце и буря: +16% урона и +12% огня"},
 polar_circuit={name="Полярный контур",description="Кристалл и грозомороз: +12% урона, льда и одна цепь"},
 genesis_loop={name="Цикл генезиса",description="Феникс и проводник: +20% урона и +10% скорости"},
 eclipse_crown={name="Корона затмения",description="Два гибрида второго поколения: +25% урона, +12% скорости и две цепи"},
 world_seed={name="Семя мироздания",description="Эгида бури и генезис: +30% урона и +15 здоровья"}
}
function M.gene_info(id) return gene_catalog[id] end
function M.synergy_info(id) return synergy_catalog[id] end
function M.gene_generation(id)
 if id=="emberheart" or id=="glacier" or id=="tempest" or id=="prismatic" then return 0 end
 for _,r in ipairs(hybrids) do if r.result==id then return r.generation end end
 return nil
end
function M.craft(state,id)
 local recipe
 for _,r in ipairs(recipes) do if r.id==id then recipe=r;break end end
 if not recipe then return false,"unknown_recipe" end
 local costs={}
 costs[recipe.a]=(costs[recipe.a] or 0)+recipe.cost
 costs[recipe.b]=(costs[recipe.b] or 0)+recipe.cost
 if recipe.extra then costs[recipe.extra]=(costs[recipe.extra] or 0)+1 end
 for kind,cost in pairs(costs) do if state.materials[kind]<cost then return false,"missing_materials" end end
 for kind,cost in pairs(costs) do state.materials[kind]=state.materials[kind]-cost end
 state.genes[recipe.result]=(state.genes[recipe.result] or 0)+1
 state.crafted=state.crafted+1
 return true,recipe.result
end
function M.crossbreed(state,parent_a,parent_b)
 if parent_a==parent_b then return nil,"parents_must_differ" end
 local result
 for _,r in ipairs(hybrids) do
  if (r.a==parent_a and r.b==parent_b) or (r.a==parent_b and r.b==parent_a) then result=r.result;break end
 end
 if not result then
  if not M.gene_generation(parent_a) or not M.gene_generation(parent_b) then return nil,"unknown_gene" end
  return nil,"incompatible"
 end
 if (state.genes[parent_a] or 0)<1 or (state.genes[parent_b] or 0)<1 then return nil,"missing_parents" end
 state.genes[parent_a]=state.genes[parent_a]-1
 state.genes[parent_b]=state.genes[parent_b]-1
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
 if owned.astral_genesis and owned.aurora_phoenix then active[#active+1]={id="eclipse_crown",name="Корона затмения",damage=0.25,rate=0.12,jumps=2} end
 if owned.tempest_aegis and owned.astral_genesis then active[#active+1]={id="world_seed",name="Семя мироздания",damage=0.3,hp=15} end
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
 luck=math.max(0,math.min(5,tonumber(luck) or 0))
 local random=rng(seed)
 local roll=random()
 local rarity=roll<0.012+(luck or 0)*0.01 and "legendary" or roll<0.08+(luck or 0)*0.02 and "epic" or roll<0.3+(luck or 0)*0.03 and "rare" or nil
 if not rarity then return nil end
 local pool={}
 for _,item in ipairs(items) do if item.rarity==rarity then pool[#pool+1]=item end end
 if #pool==0 then return nil end
 local source=pool[math.floor(random()*#pool)+1]
 local copy={};for k,v in pairs(source) do copy[k]=v end
 copy.level=1
 return copy
end
function M.roll_legendary_item(seed)
 local pool={}
 for _,item in ipairs(items) do if item.rarity=="legendary" then pool[#pool+1]=item end end
 if #pool==0 then return nil end
 local random=rng(seed);local source=pool[math.floor(random()*#pool)+1]
 local copy={};for k,v in pairs(source) do copy[k]=v end
 copy.level=1
 return copy
end
function M.roll_boss_item(seed)
 local random=rng(seed)
 local roll=random()
 local rarity=roll<0.15 and "legendary" or roll<0.45 and "epic" or roll<0.75 and "rare" or nil
 if not rarity then return nil end
 local pool={}
 for _,item in ipairs(items) do if item.rarity==rarity then pool[#pool+1]=item end end
 if #pool==0 then return nil end
 local source=pool[math.floor(random()*#pool)+1]
 local copy={};for k,v in pairs(source) do copy[k]=v end
 copy.level=1
 return copy
end
function M.item_catalog() return items end
function M.item_info(id)
 for _,item in ipairs(items) do if item.id==id then return item end end
 return nil
end
function M.add_item(state,item)
 if not item or not item.id then return false end
 local copy={};for k,v in pairs(item) do copy[k]=v end
 copy.level=math.max(1,math.min(5,math.floor(copy.level or 1)))
 state.items[#state.items+1]=copy
 return true
end
function M.gene_stats(state)
 local out={damage=1,rate=1,hp=0,fire=1,ice=1,lightning=1}
 for id,count in pairs(state.genes or {}) do
  local info=gene_catalog[id]
  local stacks=math.min(2,math.max(0,count or 0))
  if info and stacks>0 then
   out.damage=out.damage+(info.damage or 0)*stacks
   out.rate=out.rate+(info.rate or 0)*stacks
   out.hp=out.hp+(info.hp or 0)*stacks
   out.fire=out.fire+(info.fire or 0)*stacks
   out.ice=out.ice+(info.ice or 0)*stacks
   out.lightning=out.lightning+(info.lightning or 0)*stacks
  end
 end
 return out
end
function M.item_upgrade_preview(state,index)
 local item=state.items[index]
 if not item then return nil,"unknown_relic" end
 local before=M.item_stats(state)
 local next_state={materials={},genes={},synergies={},branches={},items={},crafted=state.crafted}
 for k,v in pairs(state.materials) do next_state.materials[k]=v end
 for k,v in pairs(state.genes) do next_state.genes[k]=v end
 for k,v in pairs(state.branches) do next_state.branches[k]=v end
 for i,owned in ipairs(state.items) do
  local clone={};for k,v in pairs(owned) do clone[k]=v end
  next_state.items[i]=clone
 end
 local next_level=(next_state.items[index].level or 1)+1
 if next_level>5 then return nil,"max_level" end
 next_state.items[index].level=next_level
 local after=M.item_stats(next_state)
 local delta={}
 for k,v in pairs(after) do delta[k]=v-(before[k] or 0) end
 return {before=before,after=after,delta=delta,next_level=next_level}
end
function M.item_stats(state)
 local out={damage=1,rate=1,hp=0,fire=1,ice=1,lightning=1,burn=1,slow=1,chain=0,ward=0,fortune=0,genesis=1}
 local owned={}
 for _,item in ipairs(state.items) do owned[item.id]=(owned[item.id] or 0)+1 end
 for _,item in ipairs(state.items) do
  local level=math.max(1,math.min(5,item.level or 1))
  local scale=1+0.08*(level-1)
  out.damage=out.damage*(1+(item.damage or 0)*scale)
  out.rate=out.rate*(1+(item.rate or 0)*scale)
  out.hp=out.hp+(item.hp or 0)*scale
  out.fire=out.fire*(1+(item.fire or 0)*scale)
  out.ice=out.ice*(1+(item.ice or 0)*scale)
  out.lightning=out.lightning*(1+(item.lightning or 0)*scale)
  out.burn=out.burn*(item.burn or 1)
  out.slow=out.slow*(item.slow or 1)
  out.chain=out.chain+(item.chain or 0)
  out.ward=math.min(0.5,out.ward+(item.ward or 0))
  out.fortune=out.fortune+(item.fortune or 0)
  out.genesis=out.genesis*(item.genesis or 1)
 end
 -- Two-piece genetic sets grant additive bonuses; duplicates do not increase set power.
 if owned.ash_crown and owned.ember_soul then out.damage=out.damage*1.06;out.fire=out.fire*1.08;out.hp=out.hp+8 end
 if owned.frost_lens and owned.glacial_heart then out.damage=out.damage*1.06;out.ice=out.ice*1.08;out.ward=math.min(0.5,out.ward+0.02) end
 if owned.storm_quill and owned.storm_circuit then out.damage=out.damage*1.06;out.lightning=out.lightning*1.08;out.chain=out.chain+1 end
 return out
end
function M.set_bonuses(state)
 local ids={};for _,item in ipairs(state.items or {}) do ids[item.id]=true end
 return {
  pyre=ids.ash_crown and ids.ember_soul or false,
  glacial=ids.frost_lens and ids.glacial_heart or false,
  tempest=ids.storm_quill and ids.storm_circuit or false
 }
end
function M.drop_materials(seed,kind)
 local random=rng(seed);local out={cinder=0,frost=0,storm=0,prism=0}
 local count=kind=="boss" and 4 or kind=="elite" and 2 or 1
 local element=({"cinder","frost","storm"})[math.floor(random()*3)+1]
 out[element]=count
 if kind=="boss" and random()<0.65 then out.prism=1 elseif kind=="elite" and random()<0.2 then out.prism=1 end
 return out
end
return M
