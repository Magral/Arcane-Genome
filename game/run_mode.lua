-- Множители сложности и бесконечного режима.
local M={}
local tiers={
 normal={name="Обычная",hp=1,damage=1,reward=1},
 hard={name="Трудная",hp=1.35,damage=1.18,reward=1.25},
 nightmare={name="Кошмар",hp=1.8,damage=1.42,reward=1.65},
 endless={name="Бесконечность",hp=1.25,damage=1.15,reward=1.35}
}
function M.get(id) return tiers[id] or tiers.normal end
function M.catalog() return tiers end
function M.scale(id,depth)
 local t=M.get(id);local d=math.max(0,math.floor(depth or 0))
 local growth=id=="endless" and math.min(3,1+d*0.035) or 1
 return {hp=math.min(5,t.hp*growth),damage=math.min(3,t.damage*(1+math.min(1.2,d*0.018))),reward=math.min(3,t.reward*(1+math.min(0.8,d*0.012)))}
end
function M.unlocked(meta,id)
 if id=="normal" then return true end
 if id=="hard" then return (meta.best_level or 1)>=8 end
 if id=="nightmare" then return (meta.boss_kills or 0)>=10 end
 if id=="endless" then return (meta.deepest_room or 1)>=8 end
 return false
end
function M.list(meta)
 local out={}
 for _,id in ipairs({"normal","hard","nightmare","endless"}) do if M.unlocked(meta,id) then out[#out+1]=id end end
 return out
end
return M
