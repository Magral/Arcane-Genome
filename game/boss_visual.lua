-- Пиксельные силуэты боссов и лёгкие профили анимации.
local M={}
local models={
 regrowth={
  body="matriarch",accent={0.24,0.88,0.48},scale=1.12,orbit=3.2,parts=5,pixel=9,
  pattern={"....3....","...323...","..32223..",".1222221.","122422221","112555211","..1.5.1..",".1..5..1.","....1...."},
  palette={{0.08,0.28,0.16},{0.12,0.58,0.31},{0.42,0.94,0.55},{0.92,0.82,0.32},{0.05,0.12,0.08}}
 },
 inferno={
  body="colossus",accent={1,0.28,0.08},scale=1.28,orbit=2.1,parts=7,pixel=9,
  pattern={"...111...","..12221..",".1222221.","122222221","122422221","122222221",".1.222.1.","..1.5.1..","...1.1..."},
  palette={{0.28,0.06,0.04},{0.76,0.18,0.05},{1,0.48,0.08},{1,0.88,0.28},{0.18,0.04,0.02}}
 },
 frost={
  body="ancestor",accent={0.35,0.82,1},scale=1.2,orbit=2.7,parts=6,pixel=9,
  pattern={"....1....","...121...","..12221..",".1222221.","122422221",".1222221.","..12221..","...121...","....1...."},
  palette={{0.08,0.24,0.42},{0.18,0.55,0.78},{0.58,0.88,1},{0.92,1,1},{0.04,0.12,0.24}}
 },
 storm={
  body="archon",accent={0.72,0.48,1},scale=1.16,orbit=4.1,parts=8,pixel=9,
  pattern={"1..111..1",".1122211.","122222221","122422221",".1222221.","..1.1.1..",".1..5..1.","1.......1","..1...1.."},
  palette={{0.19,0.09,0.36},{0.46,0.25,0.76},{0.78,0.62,1},{0.38,0.92,1},{0.08,0.04,0.18}}
 }
}
function M.model(id) return models[id] or models.regrowth end
function M.pose(id,time,phase)
 local m=M.model(id);local t=time or 0
 return {bob=math.sin(t*2.4)*3,rotation=math.sin(t*m.orbit)*7,orbit=math.sin(t*m.orbit)*12,scale=m.scale*(phase==2 and 1.06 or 1),pulse=0.5+0.5*math.sin(t*4.2),phase=phase or 1}
end
function M.catalog() return models end
return M
