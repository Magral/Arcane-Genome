-- Разветвлённые цепочки поручений NPC. Состояние сериализуемо в профиле v2.
local M={}
local chains={
 archivist={name="Архивариус Эйра",branches={
  {id="relic_hunt",name="Охота за реликвиями",goal={relics=2},reward={prism=3,xp=180},next="genesis"},
  {id="gene_study",name="Исследование генов",goal={genes=3},reward={cinder=4,frost=4,xp=180},next="genesis"}},
  final={id="genesis",name="Наследие генезиса",goal={bosses=1},reward={prism=5,lab_points=2,xp=400}}},
 scout={name="Следопыт Рен",branches={
  {id="biome_survey",name="Картография биомов",goal={rooms=5},reward={storm=4,xp=160},next="deep"},
  {id="predator",name="Отстрел хищников",goal={kills=20},reward={cinder=5,xp=160},next="deep"}},
  final={id="deep",name="За гранью карты",goal={rooms=12},reward={prism=4,lab_points=2,xp=350}}}
}
local function fresh() return {active=nil,branch=nil,stage=0,progress={},completed={},claimed={}} end
function M.new(state)
 local out=fresh()
 if type(state)~="table" then return out end
 if chains[state.active] then out.active=state.active end
 if type(state.branch)=="string" and #state.branch<=48 then out.branch=state.branch end
 if state.stage==1 or state.stage==2 then out.stage=state.stage end
 if not out.active then out.branch=nil;out.stage=0 end
 for npc,value in pairs(type(state.completed)=="table" and state.completed or {}) do if chains[npc] and value==true then out.completed[npc]=true end end
 local quest_ids={relic_hunt=true,gene_study=true,genesis=true,biome_survey=true,predator=true,deep=true}
 for id,value in pairs(type(state.claimed)=="table" and state.claimed or {}) do if quest_ids[id] and value==true then out.claimed[id]=true end end
 if type(state.progress)=="table" then
  for key,value in pairs(state.progress) do
   local n=tonumber(value)
   if type(key)=="string" and #key<=32 and n and n==n then out.progress[key]=math.max(0,math.min(1000000,n)) end
  end
 end
 if out.active then
  local chain=chains[out.active]
  local goal=chain.final.goal
  if out.stage==1 then
   local selected
   for _,branch in ipairs(chain.branches) do if branch.id==out.branch then selected=branch;break end end
   if not selected then out.active=nil;out.branch=nil;out.stage=0;out.progress={}
   else goal=selected.goal end
  end
  if out.active then
   for key,value in pairs(out.progress) do
    local limit=goal[key]
    if not limit then out.progress[key]=nil else out.progress[key]=math.min(limit,value) end
   end
  end
 end
 return out
end
function M.catalog() return chains end
function M.offer(state,npc)
 local chain=chains[npc];if not chain then return nil,"unknown_npc" end
 if state.completed[npc] then return nil,"completed" end
 if not state.active then return {npc=npc,name=chain.name,branches=chain.branches} end
 if state.active~=npc then return nil,"another_chain_active" end
 return M.current(state)
end
function M.accept(state,npc,branch)
 local chain=chains[npc];if not chain or state.active or state.completed[npc] then return false,"unavailable" end
 local selected
 for _,item in ipairs(chain.branches) do if item.id==branch then selected=item end end
 if not selected then return false,"unknown_branch" end
 state.active=npc;state.branch=branch;state.stage=1;state.progress={}
 return true
end
function M.current(state)
 local chain=chains[state.active];if not chain then return nil end
 return state.stage==1 and (function() for _,b in ipairs(chain.branches) do if b.id==state.branch then return b end end end)() or chain.final
end
function M.record(state,kind,amount)
 local q=M.current(state)
 if not q or type(kind)~="string" or not q.goal[kind] then return false end
 local n=tonumber(amount) or 0
 if n~=n or n<0 then return false end
 state.progress[kind]=math.min(q.goal[kind],(state.progress[kind] or 0)+n)
 return M.ready(state)
end
function M.ready(state)
 local q=M.current(state);if not q then return false end
 for key,need in pairs(q.goal) do if (state.progress[key] or 0)<need then return false end end
 return true
end
function M.claim(state)
 if not M.ready(state) then return nil,"not_ready" end
 local npc=state.active;local chain=chains[npc];local q=M.current(state)
 state.claimed=type(state.claimed)=="table" and state.claimed or {}
 if state.claimed[q.id] then return nil,"already_claimed" end
 local reward={};for k,v in pairs(q.reward or {}) do reward[k]=v end
 state.claimed[q.id]=true
 if state.stage==1 then state.stage=2;state.progress={};return reward,"next_stage" end
 state.completed[npc]=true;state.active=nil;state.branch=nil;state.stage=0;state.progress={}
 return reward,"completed"
end
function M.progress(state) return M.current(state),state.progress end
function M.npcs() return {"archivist","scout"} end
return M
