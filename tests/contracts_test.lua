package.path="./?.lua;./?/init.lua;"..package.path
local contracts=require "game.contracts"
local state=contracts.generate(7,3)
local c=state[1]
local key=next(c.goal)
local goal=c.goal[key]
state.progress[c.id]=1.9
assert(contracts.progress_text(state,c)=="1/"..tostring(goal))
state.progress[c.id]=goal+20.5
assert(contracts.progress_text(state,c)==tostring(goal).."/"..tostring(goal))
local nested={progress={[c.id]={[key]=2.8}}}
assert(contracts.progress_text(nested,c)=="2/"..tostring(goal))
print("Отображение прогресса контрактов: OK")
