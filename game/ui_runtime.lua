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
 local width=math.max(1,w-36)
 local function row(key,y,x,span,height)
  r[key]={x=x,y=y,w=span,h=height or 20}
 end
 -- Three quiet location lines and compact player bars sit in the upper frame.
 row("title",h-28,112,math.max(1,w-230),20)
 row("biome_label",h-54,112,math.max(1,w-230),18)
 row("route_label",h-78,112,math.max(1,w-230),18)
 row("health_label",h-98,116,108,18)
 row("progress_label",h-120,116,132,18)
 row("material_label",h-142,112,math.max(1,w-144),18)
 -- Six touch controls share one evenly spaced row.
 local cell=width/6
 for i,key in ipairs(M.menu_button_keys) do
  row(key,h-176,18+(i-1)*cell,cell,42)
 end
 -- Secondary status stays close to the bottom actions.
 row("status_label",148,18,width,20)
 row("mutation_label",122,18,width,20)
 row("element_label",96,18,width,20)
 row("evolution_label",70,18,width,20)
 for i,key in ipairs({"recipe_button","craft_button","cross_button","evolve_button"}) do
  row(key,26,18+(i-1)*width/4,width/4,44)
 end
 return r
end

function M.map_touch(gui_w,gui_h,window_w,window_h,x,y)
 if gui_w<=0 or gui_h<=0 or window_w<=0 or window_h<=0 then return x,y end
 local scale=math.min(window_w/gui_w,window_h/gui_h)
 local offset_x=(window_w-gui_w*scale)*0.5
 local offset_y=(window_h-gui_h*scale)*0.5
 local screen_x=x*window_w/gui_w
 local screen_y=(gui_h-y)*window_h/gui_h
 return (screen_x-offset_x)/scale,gui_h-(screen_y-offset_y)/scale
end

function M.ratio(value,maximum)
 return math.max(0,math.min(1,(tonumber(value) or 0)/math.max(1,tonumber(maximum) or 1)))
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
