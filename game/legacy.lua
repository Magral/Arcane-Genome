-- Наследуемые генетические признаки. Бонусы ограничены, чтобы не ломать баланс.
local M={}
local order={"power","vitality","fortune"}
function M.defaults() return {power=0,vitality=0,fortune=0,points=0,runs=0} end
function M.normalize(value)
 local out=M.defaults()
 for _,k in ipairs({"power","vitality","fortune","points","runs"}) do
  local n=type(value)=="table" and tonumber(value[k]) or 0
  if n and n==n then out[k]=math.max(0,math.min(k=="points" and 30 or 10,math.floor(n))) end
 end
 return out
end
function M.complete(meta,run)
 meta.legacy=M.normalize(meta.legacy)
 local score=math.floor(math.max(0,run.seconds or 0)/1800)+math.floor(math.max(0,run.bosses or 0)/3)
 local requested=math.min(3,score)
 local legacy=meta.legacy
 local earned=0
 for i=1,requested do
  local granted=false
  for offset=0,#order-1 do
   local index=(legacy.runs+i+offset-1)%#order+1
   local stat=order[index]
   if legacy[stat]<10 then
    legacy[stat]=legacy[stat]+1;legacy.points=legacy.points+1;earned=earned+1;granted=true;break
   end
  end
  if not granted then break end
 end
 legacy.runs=legacy.runs+1
 return earned,legacy
end
function M.bonuses(meta)
 local l=M.normalize(meta and meta.legacy)
 return {damage=1+l.power*0.025,max_hp=l.vitality*3,fortune=l.fortune*0.02,points=l.points}
end
return M
