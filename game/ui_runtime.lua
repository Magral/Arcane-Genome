local M={}
-- Координаты выбора в логическом пространстве GUI.
function M.column(x,w,n)
 return math.max(1,math.min(n,math.floor(x/w*n)+1))
end
function M.changed(cache,key,value)
 if cache[key]==value then return false end
 cache[key]=value
 return true
end

-- Прямоугольники HUD в логических координатах; строки не пересекаются.
function M.layout(w,h)
 local r={}
 local function row(key,y,x,width)
  r[key]={x=x,y=y,w=width,h=24}
 end
 local width=w-36
 row("title",h-24,18,width)
 row("biome_label",h-52,18,width)
 row("route_label",h-80,18,width)
 for i,key in ipairs({"quest_button","contract_button","lab_button"}) do
  row(key,h-110,18+(i-1)*width/3,width/3)
 end
 row("difficulty_label",h-138,18,width)
 for i,key in ipairs({"recipe_button","craft_button","cross_button","evolve_button"}) do
  row(key,18,18+(i-1)*width/4,width/4)
 end
 row("evolution_label",46,18,width)
 row("status_label",74,18,width)
 row("element_label",102,18,width/2)
 row("health_label",102,18+width/2,width/2)
 row("mutation_label",130,18,width/2)
 row("progress_label",130,18+width/2,width/2)
 row("material_label",158,18,width)
 return r
end
function M.estimate_text_metrics(value,font_size)
 local text=tostring(value or "")
 local characters=0
 for i=1,#text do
  local byte=string.byte(text,i)
  if byte<128 or byte>=192 then characters=characters+1 end
 end
 local size=tonumber(font_size) or 18
 return {width=characters*size*0.56,height=size*1.2,characters=characters}
end
function M.fit(r,width,height)
 return math.min(1,(r.w-8)/math.max(1,width),(r.h-2)/math.max(1,height))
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
