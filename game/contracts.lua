-- Детерминированные контракты забега, не зависящие от системных часов.
local M={}
local pool={
 {id="exterminator",name="Зачистка",goal={kills=35},reward={cinder=5,xp=180}},
 {id="colossus",name="Охота на колоссов",goal={bosses=2},reward={prism=3,xp=260}},
 {id="explorer",name="Исследователь",goal={rooms=8},reward={frost=5,xp=180}},
 {id="collector",name="Коллекционер",goal={relics=3},reward={storm=5,xp=220}},
 {id="survivor",name="Выживший",goal={minutes=20},reward={prism=2,xp=240}},
 {id="mutant",name="Эволюционный отбор",goal={elites=12},reward={cinder=4,storm=3,xp=200}}
}
function M.generate(seed,count)
 seed=tonumber(seed) or 1;if seed~=seed then seed=1 end
 local state=(math.floor(seed)*48271)%2147483647;if state<=0 then state=1 end
 local out={claimed={},progress={}}
 local used={}
 for i=1,math.max(0,math.min(#pool,math.floor(tonumber(count) or 3))) do
  state=state*16807%2147483647
  local index=math.floor(state/2147483647*#pool)+1
  while used[index] do index=index%#pool+1 end
  used[index]=true
  local p=pool[index]
  local goal,reward={},{};for k,v in pairs(p.goal) do goal[k]=v end;for k,v in pairs(p.reward) do reward[k]=v end
  out[i]={id=p.id,name=p.name,goal=goal,reward=reward}
  out.progress[p.id]=0
 end
 return out
end
local function finite_nonnegative(value)
 local n=tonumber(value)
 return n and n==n and n>=0 and n or 0
end
function M.normalize(state)
 local out={claimed={},progress={}}
 if type(state)~="table" then return out end
 local allowed={}
 for _,p in ipairs(pool) do allowed[p.id]=true end
 if type(state.claimed)=="table" then
  for id,value in pairs(state.claimed) do if allowed[id] and value==true then out.claimed[id]=true end end
 end
 for i,c in ipairs(state) do
  if i<=#pool and type(c)=="table" and type(c.id)=="string" and allowed[c.id] then
   local template
   for _,p in ipairs(pool) do if p.id==c.id then template=p;break end end
   if template and not out[c.id] then
    local goal,reward={},{}
    for k,v in pairs(template.goal) do goal[k]=v end
    for k,v in pairs(template.reward) do reward[k]=v end
    out[#out+1]={id=template.id,name=template.name,goal=goal,reward=reward}
    out[c.id]=true
   end
  end
 end
 for _,c in ipairs(out) do
  local raw=type(state.progress)=="table" and state.progress[c.id] or 0
  local key=next(c.goal)
  local value=type(raw)=="table" and raw[key] or raw
  out.progress[c.id]=math.min(c.goal[key],finite_nonnegative(value))
 end
 return out
end
function M.record(state,kind,amount)
 if type(state)~="table" or type(kind)~="string" then return end
 local n=finite_nonnegative(amount)
 for _,c in ipairs(state) do
  local need=c.goal and c.goal[kind]
  if need then
   local current=state.progress[c.id] or 0
   if type(current)=="table" then current[kind]=math.min(need,(current[kind] or 0)+n)
   else state.progress[c.id]=math.min(need,current+n) end
  end
 end
end
function M.progress_text(state,c)
 if type(c)~="table" or type(c.goal)~="table" then return "0/0" end
 local key=next(c.goal)
 local goal=finite_nonnegative(c.goal[key])
 local raw=type(state)=="table" and type(state.progress)=="table" and state.progress[c.id] or 0
 local value=type(raw)=="table" and raw[key] or raw
 value=math.min(goal,math.floor(finite_nonnegative(value)))
 return tostring(value).."/"..tostring(math.floor(goal))
end
function M.ready(state,c)
 if type(state)~="table" or type(c)~="table" or type(c.goal)~="table" then return false end
 local progress=state.progress and state.progress[c.id]
 for key,need in pairs(c.goal) do
  local value=type(progress)=="table" and progress[key] or progress
  if finite_nonnegative(value)<need then return false end
 end
 return true
end
function M.claim(state,id)
 if type(state)~="table" then return nil,"unknown_contract" end
 state.claimed=type(state.claimed)=="table" and state.claimed or {}
 if state.claimed[id] then return nil,"claimed" end
 for _,c in ipairs(state) do if c.id==id then
  if not M.ready(state,c) then return nil,"not_ready" end
  state.claimed[id]=true
  local reward={};for k,v in pairs(c.reward or {}) do reward[k]=v end
  return reward
 end end
 return nil,"unknown_contract"
end
function M.catalog() return pool end
return M
