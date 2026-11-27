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
function M.new(state) return state or fresh() end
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
 if not state.active then return false end
 state.progress[kind]=(state.progress[kind] or 0)+math.max(0,amount or 0)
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
 local reward=q.reward
 if state.stage==1 then state.stage=2;state.progress={};return reward,"next_stage" end
 state.completed[npc]=true;state.active=nil;state.branch=nil;state.stage=0;state.progress={}
 return reward,"completed"
end
function M.progress(state) return M.current(state),state.progress end
function M.npcs() return {"archivist","scout"} end
return M
