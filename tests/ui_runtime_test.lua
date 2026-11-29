local ui=require "game.ui_runtime"
local sizes={{720,1280},{720,1440},{720,1600},{720,1760},{1080,2400}}
for _,size in ipairs(sizes) do
 local w,h=size[1],size[2]
 local layout=ui.layout(w,h)
 for key,r in pairs(layout) do
  assert(r.x>=0 and r.x+r.w<=w+0.01 and r.y-r.h*0.5>=0 and r.y+r.h*0.5<=h+0.01,key)
  for other,q in pairs(layout) do
   if key~=other then
    local overlaps_x=r.x<q.x+q.w and q.x<r.x+r.w
    local overlaps_y=math.abs(r.y-q.y)<(r.h+q.h)*0.5
    assert(not (overlaps_x and overlaps_y),key..":"..other)
   end
  end
 end
 for i,key in ipairs(ui.menu_button_keys) do
  local r=layout[key]
  assert(ui.button_at(layout,r.x+r.w*0.5,r.y)==key,key)
  assert(r.h>=40 and r.w>=90,key)
 end
 for i,key in ipairs({"recipe_button","craft_button","cross_button","evolve_button"}) do
  local r=layout[key]
  assert(ui.action(layout,r.x+r.w*0.5,r.y)==i,key)
 end
end
local x,y=ui.map_touch(720,1280,720,1600,662,1126)
assert(math.abs(x-662)<1 and math.abs(y-1248)<2, tostring(x)..":"..tostring(y))
x,y=ui.map_touch(720,1280,1080,2400,662,1126)
assert(math.abs(x-662)<1 and math.abs(y-1248)<2, tostring(x)..":"..tostring(y))
x,y=ui.map_touch(720,1280,720,1280,445,1098)
assert(x==445 and y==1098)
assert(ui.ratio(50,100)==0.5 and ui.ratio(-2,100)==0 and ui.ratio(130,100)==1)
local labels={quest_button="ЗАДАНИЯ",contract_button="КОНТР.",lab_button="ЛАБА",character_button="ГЕНОМ",inventory_button="СУМКА",difficulty_label="Обычная"}
for _,size in ipairs({{720,1280},{720,1600},{1080,2400}}) do
 local layout=ui.layout(size[1],size[2])
 for key,label in pairs(labels) do
  local r=layout[key]
  local metrics=ui.estimate_text_metrics(label,40)
  local scale=ui.fit(r,metrics.width,metrics.height)
  assert(metrics.width*scale<=r.w-8+0.01,key..": fitted text width")
  assert(metrics.height*scale<=r.h-2+0.01,key..": fitted text height")
 end
end
local cache={}
assert(ui.changed(cache,"hp","100"))
assert(not ui.changed(cache,"hp","100"))
assert(ui.changed(cache,"hp","99"))
local p={}
local fps,worst=ui.frame(p,5)
assert(fps==0.2 and worst==5000)
print("Adaptive HUD, letterboxed touch mapping and bars passed")
