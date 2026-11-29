local M={}
M.menu_button_keys={"quest_button","contract_button","lab_button","character_button","inventory_button","difficulty_label"}
M.recipe_button_keys={"recipe_button","craft_button","cross_button","evolve_button"}
M.button_keys={"quest_button","contract_button","lab_button","character_button","inventory_button","difficulty_label","recipe_button","craft_button","cross_button","evolve_button"}
-- Координаты выбора в логическом пространстве GUI.
function M.column(x,w,n)
 return math.max(1,math.min(n,math.floor(x/w*n)+1))
end
function M.changed(cache,key,value)
 if cache[key]==value then return false end
 cache[key]=value
 return true
end

-- Прямоугольники HUD в логических координатах; кнопкам выделено место под палец.
function M.layout(w,h)
 local r={}
 local function row(key,y,x,width,height)
  r[key]={x=x,y=y,w=width,h=height or 24}
 end
 local width=w-36
 row("title",h-24,18,width)
 row("biome_label",h-52,18,width)
 row("route_label",h-80,18,width)
 for i,key in ipairs({"quest_button","contract_button","lab_button"}) do
  row(key,h-128,18+(i-1)*width/3,width/3,44)
 end
 row("difficulty_label",h-182,18,width/2,44)
 row("character_button",h-182,18+width/2,width/4,44)
 row("inventory_button",h-182,18+width*3/4,width/4,44)
 for i,key in ipairs({"recipe_button","craft_button","cross_button","evolve_button"}) do
  row(key,24,18+(i-1)*width/4,width/4,44)
 end
 row("evolution_label",76,18,width)
 row("status_label",106,18,width)
 row("element_label",136,18,width/2)
 row("health_label",136,18+width/2,width/2)
 row("mutation_label",166,18,width/2)
 row("progress_label",166,18+width/2,width/2)
 row("material_label",196,18,width)
 return r
end
function M.button_at(layout,x,y)
 for _,key in ipairs(M.menu_button_keys) do
  if M.hit(layout[key],x,y) then return key end
 end
end
function M.estimate_text_metrics(value,font_size)
 local text=tostring(value or "")
 local characters=0
 for i=1,#text do
  local byte=string.byte(text,i)
  if byte<128 or byte>=192 then characters=characters+1 end
 end
 local size=tonumber(font_size) or 18
 return {width=characters*size*0.72,height=size*1.2,characters=characters}
end
function M.fit(r,width,height)
 local cap=r.h>=40 and 0.58 or 0.42
 return math.min(cap,(r.w-8)/math.max(1,width),(r.h-2)/math.max(1,height))
end
function M.action(layout,x,y)
 for i,key in ipairs({"recipe_button","craft_button","cross_button","evolve_button"}) do
  if M.hit(layout[key],x,y) then return i end
 end
end
function M.hit(r,x,y)
 return x>=r.x and x<r.x+r.w and math.abs(y-r.y)<=r.h/2
end
function M.frame(p,dt)
 p.frames=(p.frames or 0)+1
 p.elapsed=(p.elapsed or 0)+dt
 p.worst=math.max(p.worst or 0,dt)
 if p.elapsed>=5 then
  local fps,worst=p.frames/p.elapsed,p.worst*1000
  p.frames,p.elapsed,p.worst=0,0,0
  return fps,worst
 end
end
return M
