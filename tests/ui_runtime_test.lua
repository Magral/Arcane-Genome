local ui=require "game.ui_runtime"
for _,size in ipairs({{720,1280},{720,1440},{720,1600},{720,1760},{1080,2400}}) do
 local w,h=size[1],size[2]
 for i=1,3 do assert(ui.column(w*(i-0.5)/3,w,3)==i) end
 assert(ui.column(0,w,3)==1 and ui.column(w,w,3)==3)
 assert(ui.column(-1,w,3)==1 and ui.column(w+1,w,3)==3)
 assert(ui.column(w/3,w,3)==2 and ui.column(w*2/3,w,3)==3)
end
local cache={}
assert(ui.changed(cache,"hp","100"))
assert(not ui.changed(cache,"hp","100"))
assert(ui.changed(cache,"hp","99"))
assert(ui.changed(cache,"xp","99"))
print("OK: logical touch columns and HUD change detection")

local ui=require "game.ui_runtime"
for _,s in ipairs({{720,1280},{720,1440},{720,1600},{720,1760},{1080,2400}}) do
 local layout=ui.layout(s[1],s[2])
 for k,r in pairs(layout) do
  assert(r.x>=0 and r.x+r.w<=s[1] and r.y-r.h/2>=0 and r.y+r.h/2<=s[2],k)
  assert(ui.hit(r,r.x+r.w/2,r.y))
  for other,q in pairs(layout) do
   if k~=other then assert(not (r.x<q.x+q.w and q.x<r.x+r.w and math.abs(r.y-q.y)<(r.h+q.h)/2),k..":"..other) end
  end
 end
end
local p={}
local fps,worst=ui.frame(p,5)
assert(fps==0.2 and worst==5000)
print("HUD layout and frame diagnostics passed")
