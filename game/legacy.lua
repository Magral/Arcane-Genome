-- Наследуемые генетические признаки. Бонусы ограничены, чтобы не ломать баланс.
local M={}
local order={"power","vitality","fortune"}
function M.defaults() return {power=0,vitality=0,fortune=0,points=0,runs=0} end
function M.normalize(value)
 local out=M.defaults()
 for _,k in ipairs({"power","vitality","fortune","points","runs"}) do
  local n=type(value)=="table" and tonumber(value[k]) or 0
  if n and n==n then out[k]=math.max(0,math.min(k=="runs" and 1000000000 or k=="points" and 30 or 10,math.floor(n))) end
 end
 return out
end
function M.complete(meta,run)
 meta.legacy=M.normalize(meta.legacy)
 run=type(run)=="table" and run or {}
 local seconds=math.max(0,tonumber(run.seconds) or 0)
 local bosses=math.max(0,tonumber(run.bosses) or 0)
 -- One legacy point per qualifying run: 20 minutes OR three boss kills.
 -- This makes the full 30-point inheritance tree a long-term, ~30-run goal.
 local earned=(seconds>=1200 or bosses>=3) and 1 or 0
 local legacy=meta.legacy
 local granted=false
 if earned>0 and legacy.points<30 then
  for offset=0,#order-1 do
   local index=(legacy.runs+offset)%#order+1
   local stat=order[index]
   if legacy[stat]<10 then
    legacy[stat]=legacy[stat]+1
    legacy.points=legacy.points+1
    granted=true
    break
   end
  end
 end
 earned=granted and 1 or 0
 legacy.runs=legacy.runs+1
 return earned,legacy
end
function M.bonuses(meta)
 local l=M.normalize(meta and meta.legacy)
 return {damage=1+l.power*0.025,max_hp=l.vitality*3,fortune=l.fortune*0.02,points=l.points}
end
return M
