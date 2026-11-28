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
 for i,key in ipairs({"element_label","health_label","mutation_label","status_label","progress_label","material_label","evolution_label"}) do
  row(key,18+(i-1)*28,18,width)
 end
 return r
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
