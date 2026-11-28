-- Чистая математика движения частиц без чтения состояния GUI-узлов.
local M={}
local function finite(value,fallback)
 local n=tonumber(value)
 if not n or n~=n or n==math.huge or n==-math.huge then return fallback end
 return n
end
function M.advance(particle,dt)
 if type(particle)~="table" then return false end
 local step=finite(dt,0)
 if step<0 then step=0 end
 step=math.min(step,1)
 particle.x=finite(particle.x,0)+finite(particle.vx,0)*step
 particle.y=finite(particle.y,0)+finite(particle.vy,0)*step
 particle.life=finite(particle.life,0)-step
 return particle.life>0
end
return M
