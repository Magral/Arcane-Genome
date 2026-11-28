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
