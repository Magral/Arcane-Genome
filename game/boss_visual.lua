-- Параметры уникальных пиксельных моделей боссов и циклов анимации.
local M={}
local models={
 regrowth={body="matriarch",accent={0.24,0.88,0.48},scale=1.12,orbit=3.2,parts=5},
 inferno={body="colossus",accent={1,0.28,0.08},scale=1.28,orbit=2.1,parts=7},
 frost={body="ancestor",accent={0.35,0.82,1},scale=1.2,orbit=2.7,parts=6},
 storm={body="archon",accent={0.72,0.48,1},scale=1.16,orbit=4.1,parts=8}
}
function M.model(id) return models[id] or models.regrowth end
function M.pose(id,time,phase)
 local m=M.model(id);local t=time or 0
 return {bob=math.sin(t*2.4)*4,rotation=math.sin(t*m.orbit)*7,orbit=math.sin(t*m.orbit)*22,scale=m.scale*(phase==2 and 1.08 or 1),pulse=0.5+0.5*math.sin(t*4.2),phase=phase or 1}
end
function M.catalog() return models end
return M
