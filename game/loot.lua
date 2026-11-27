local evolution=require "game.evolution"
local M={}
function M.drop(seed,kind,bonus)
 local s=(math.floor(seed)*104729)%2147483647
 if s<=0 then s=s+2147483646 end
 s=s*16807%2147483647
 local r=s/2147483647
 local xp=kind=="boss" and 24 or kind=="elite" and 8 or kind=="stalker" and 5 or 3
 local chance=kind=="boss" and 1 or math.min(0.8,0.18+(bonus or 0)*0.08)
 local materials=evolution.drop_materials(seed+7919,kind)
 if r>=chance then materials={cinder=0,frost=0,storm=0,prism=0} end
 local item
 if kind=="boss" then item=evolution.roll_boss_item(seed+104729)
 else item=evolution.roll_item(seed+104729,bonus or 0) end
 return {xp=xp,materials=materials,rare=item~=nil,item=item,roll=r}
end
return M
