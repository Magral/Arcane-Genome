-- Версионируемый профиль кампании. Хранилище можно подменить в тестах.
local M={}
local legacy=require "game.legacy"
M.VERSION=2
local function copy(value,depth)
 if type(value)~="table" or (depth or 0)>8 then return value end
 local out={}
 for k,v in pairs(value) do
  if type(k)=="string" or type(k)=="number" then out[k]=copy(v,(depth or 0)+1) end
 end
 return out
end
local function defaults()
 return {version=M.VERSION,meta={total_runs=0,total_kills=0,total_xp=0,best_level=1,total_run_seconds=0,best_run_seconds=0,long_runs=0,deepest_room=1,lab_points=0,research={power=0,vitality=0,fortune=0},legacy=legacy.defaults(),boss_kills=0,biomes_seen={}},quests={active=nil,branch=nil,stage=0,progress={},completed={},claimed={}},contracts={claimed={},progress={}},difficulty="normal",evolution={materials={cinder=0,frost=0,storm=0,prism=0},genes={},synergies={},branches={},items={},crafted=0},unlocked={}}
end
local function safe_integer(value,fallback,maximum)
 local n=tonumber(value)
 if not n or n~=n or n==math.huge or n==-math.huge then return fallback end
 return math.max(0,math.min(maximum,math.floor(n)))
end
local function valid_number(v,lo,hi)
 return type(v)=="number" and v==v and v>=lo and v<=hi
end
local function normalize(data)
 local p=defaults()
 if type(data)~="table" then return p end
 local meta=type(data.meta)=="table" and data.meta or {}
 for _,k in ipairs({"total_runs","total_kills","total_xp","best_level","total_run_seconds","best_run_seconds","long_runs","deepest_room","lab_points","boss_kills"}) do
  local lo=(k=="best_level" or k=="deepest_room") and 1 or 0
  if valid_number(meta[k],lo,1000000000) then p.meta[k]=math.floor(meta[k]) end
 end
 local research=type(meta.research)=="table" and meta.research or {}
 p.meta.legacy=legacy.normalize(meta.legacy)
 if meta.selected_difficulty=="normal" or meta.selected_difficulty=="hard" or meta.selected_difficulty=="nightmare" or meta.selected_difficulty=="endless" then p.meta.selected_difficulty=meta.selected_difficulty end
 for _,k in ipairs({"power","vitality","fortune"}) do
  if valid_number(research[k],0,5) then p.meta.research=p.meta.research or {};p.meta.research[k]=math.floor(research[k]) end
 end
 local e=type(data.evolution)=="table" and data.evolution or {}
 local mats=type(e.materials)=="table" and e.materials or {}
 for _,k in ipairs({"cinder","frost","storm","prism"}) do
  if valid_number(mats[k],0,1000000) then p.evolution.materials[k]=math.floor(mats[k]) end
 end
 for k,v in pairs(type(e.genes)=="table" and e.genes or {}) do
  if type(k)=="string" and #k<=48 and valid_number(v,0,10000) then p.evolution.genes[k]=math.floor(v) end
 end
 for k,v in pairs(type(e.branches)=="table" and e.branches or {}) do
  if type(k)=="string" and type(v)=="string" then p.evolution.branches[k]=v end
 end
 p.evolution.items={}
 for i,item in ipairs(type(e.items)=="table" and e.items or {}) do
  if i>100 then break end
  if type(item)=="table" and type(item.id)=="string" and #item.id<=48 then
   local copy_item={id=item.id}
   if type(item.name)=="string" then copy_item.name=item.name end
   if item.rarity=="rare" or item.rarity=="epic" or item.rarity=="legendary" then copy_item.rarity=item.rarity end
   if valid_number(item.level,1,5) then copy_item.level=math.floor(item.level) else copy_item.level=1 end
   for _,stat in ipairs({"damage","rate","hp","fire","ice","lightning","burn","slow","chain","ward","fortune","genesis"}) do
    if valid_number(item[stat],0,10) then copy_item[stat]=item[stat] end
   end
   if valid_number(item.generation,0,2) then copy_item.generation=math.floor(item.generation) end
   for _,field in ipairs({"effect","effect_name","description"}) do
    if type(item[field])=="string" and #item[field]<=160 then copy_item[field]=item[field] end
   end
   p.evolution.items[#p.evolution.items+1]=copy_item
  end
 end
 if valid_number(e.crafted,0,1000000) then p.evolution.crafted=math.floor(e.crafted) end
 p.unlocked=type(data.unlocked)=="table" and copy(data.unlocked) or {}
 if type(data.quests)=="table" then
  local q=data.quests;p.quests.active=type(q.active)=="string" and q.active or nil;p.quests.branch=type(q.branch)=="string" and q.branch or nil
  p.quests.stage=valid_number(q.stage,0,2) and math.floor(q.stage) or 0
  for _,field in ipairs({"progress","completed","claimed"}) do if type(q[field])=="table" then p.quests[field]=copy(q[field]) end end
 end
 if type(data.contracts)=="table" then
  for _,field in ipairs({"claimed","progress"}) do if type(data.contracts[field])=="table" then p.contracts[field]=copy(data.contracts[field]) end end
  if type(data.contracts.list)=="table" then p.contracts.list=copy(data.contracts.list) end
 end
 if data.difficulty=="normal" or data.difficulty=="hard" or data.difficulty=="nightmare" or data.difficulty=="endless" then p.difficulty=data.difficulty end
 local seen=type(meta.biomes_seen)=="table" and meta.biomes_seen or {}
 for _,id in ipairs({"verdant","ashen","glacial","storm"}) do
  p.meta.biomes_seen[id]=seen[id]==true
 end
 return p
end
function M.defaults() return defaults() end
function M.normalize(data) return normalize(data) end
function M.snapshot(profile)
 return normalize(profile)
end
local function profile_path(storage)
 if type(storage.get_save_file)=="function" then
  return storage.get_save_file("ArcaneGenome","arcane_genome_profile")
 end
 return "arcane_genome_profile"
end
function M.load(storage)
 storage=storage or sys
 if not storage or type(storage.load)~="function" then return defaults(),"storage_unavailable" end
 local ok,data=pcall(function() return storage.load(profile_path(storage)) end)
 if not ok then return defaults(),"load_failed" end
 if data==nil then return defaults(),"new_profile" end
 if type(data)~="table" then return defaults(),"invalid_profile_data" end
 local stored_version=tonumber(data.version)
 if stored_version and stored_version>M.VERSION then return defaults(),"unsupported_profile_version" end
 return normalize(data),"loaded"
end
function M.store(profile,storage)
 storage=storage or sys
 if not storage or type(storage.save)~="function" then return false,"storage_unavailable" end
 local safe=normalize(profile)
 local ok,result,err=pcall(function() return storage.save(profile_path(storage),safe) end)
 if not ok or result==false then return false,err or result or "save_failed" end
 return true
end
function M.record_run(profile,seconds,deepest_room,summary)
 profile=type(profile)=="table" and profile or defaults()
 profile.meta=type(profile.meta)=="table" and profile.meta or defaults().meta
 local duration=safe_integer(seconds,0,1000000000)
 local depth=math.max(1,safe_integer(deepest_room,1,1000000000))
 profile.meta.best_run_seconds=math.max(profile.meta.best_run_seconds or 0,duration)
 profile.meta.deepest_room=math.max(profile.meta.deepest_room or 1,depth)
 if duration>=1800 then profile.meta.long_runs=(profile.meta.long_runs or 0)+1 end
 local bosses=safe_integer(type(summary)=="table" and summary.bosses or 0,0,1000000)
 local earned=legacy.complete(profile.meta,{seconds=duration,bosses=bosses})
 return duration>=1800,earned
end
function M.award_meta_xp(profile,amount)
 profile=type(profile)=="table" and profile or defaults()
 profile.meta=type(profile.meta)=="table" and profile.meta or defaults().meta
 local meta=profile.meta
 local safe_amount=safe_integer(amount,0,1000000000)
 local total=safe_integer(meta.total_xp,0,1000000000000)
 local old_points=math.floor(total/100)
 meta.total_xp=math.min(1000000000000,total+safe_amount)
 local new_points=math.floor(meta.total_xp/100)
 meta.lab_points=safe_integer(meta.lab_points,0,1000000000)+(new_points-old_points)
 return new_points-old_points
end
function M.copy(value) return copy(value) end
return M
