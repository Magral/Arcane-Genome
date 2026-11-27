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
 local state=(math.floor(seed or 1)*48271)%2147483647;if state<=0 then state=1 end
 local out={claimed={},progress={}}
 local used={}
 for i=1,math.min(count or 3,#pool) do
  state=state*16807%2147483647
  local index=math.floor(state/2147483647*#pool)+1
  while used[index] do index=index%#pool+1 end
  used[index]=true
  local p=pool[index]
  out[i]={id=p.id,name=p.name,goal=p.goal,reward=p.reward}
  out.progress[p.id]=0
 end
 return out
end
function M.record(state,kind,amount)
 if not state then return end
 for _,c in ipairs(state) do
  local need=c.goal[kind]
  if need then state.progress[c.id]=math.min(need,(state.progress[c.id] or 0)+math.max(0,amount or 0)) end
 end
end
function M.ready(state,c)
 if not state or not c then return false end
 for key,need in pairs(c.goal) do
  local value=key=="minutes" and (state.progress[c.id] or 0) or (state.progress[c.id..":"..key] or state.progress[c.id] or 0)
  if value<need then return false end
 end
 return false
end
function M.claim(state,id)
 if not state or state.claimed[id] then return nil,"claimed" end
 for _,c in ipairs(state) do if c.id==id then
  local amount=state.progress[id] or 0
  local target
  for _,v in pairs(c.goal) do target=v end
  if amount<target then return nil,"not_ready" end
  state.claimed[id]=true;return c.reward
 end end
 return nil,"unknown_contract"
end
function M.catalog() return pool end
return M
