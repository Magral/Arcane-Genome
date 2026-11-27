local M={}
function M.apply(t,k,p,d)
 t.effects=t.effects or {}
 if k=="burn" then t.effects.burn={power=p or 1,time=d or 3,tick=0}
 elseif k=="freeze" then t.effects.freeze={time=d or 1.5}
 elseif k=="chain" then t.effects.chain={power=p or 2,time=0.25} end
end
function M.update(t,dt)
 local burn_damage,chain_damage=0,0
 local e=t.effects or {}
 if e.burn then
  e.burn.time=e.burn.time-dt
  e.burn.tick=e.burn.tick-dt
  if e.burn.tick<=0 then burn_damage=burn_damage+e.burn.power;e.burn.tick=0.6 end
  if e.burn.time<=0 then e.burn=nil end
 end
 if e.freeze then e.freeze.time=e.freeze.time-dt;if e.freeze.time<=0 then e.freeze=nil end end
 if e.chain then chain_damage=chain_damage+e.chain.power;e.chain=nil end
 return burn_damage+chain_damage,burn_damage,chain_damage
end
function M.speed_multiplier(t) return t.effects and t.effects.freeze and 0.35 or 1 end
return M
