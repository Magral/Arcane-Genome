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

for _,s in ipairs({{720,1280},{720,1440},{720,1600},{720,1760},{1080,2400}}) do
 local l=ui.layout(s[1],s[2])
 for i,key in ipairs({"recipe_button","craft_button","cross_button","evolve_button"}) do
  local r=l[key]
  assert(ui.action(l,r.x+r.w/2,r.y)==i)
 end
 assert(ui.action(l,s[1]/2,74)==nil)
 assert(ui.fit(l.progress_label,1000,40)<1)
 assert(ui.fit(l.progress_label,10,10)==0.42)
end

for _,s in ipairs({{720,1280},{720,1440},{720,1600},{720,1760},{1080,2400}}) do
 local l=ui.layout(s[1],s[2])
 for _,key in ipairs(ui.button_keys) do
  assert(l[key].h>=44,key)
 end
 for _,key in ipairs(ui.menu_button_keys) do
  local r=l[key]
  assert(ui.button_at(l,r.x+r.w/2,r.y)==key,key)
  assert(ui.button_at(l,r.x+2,r.y)==key,key..":left edge")
  assert(ui.button_at(l,r.x+r.w-2,r.y)==key,key..":right edge")
 end
 assert(ui.button_at(l,0,0)==nil)
end
local labels={quest_button="ЗАДАНИЯ",contract_button="КОНТРАКТЫ",lab_button="ЛАБОРАТОРИЯ",character_button="ПЕРСОНАЖ",inventory_button="ИНВЕНТАРЬ",difficulty_label="СЛОЖНОСТЬ: ОБЫЧНАЯ"}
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
print("Adaptive HUD labels remain inside mobile buttons")
local ascii=ui.estimate_text_metrics("ARCANE",18)
assert(ascii.characters==6 and ascii.width>0 and ascii.height>0)
local cyrillic=ui.estimate_text_metrics("Мутация",18)
assert(cyrillic.characters==7 and cyrillic.width==7*18*0.72)
print("HUD text metric fallback passed")
