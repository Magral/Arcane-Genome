-- Чистая математика движения частиц без чтения состояния GUI-узлов.
local M={}
local LIMIT=10000000
local function finite(value,fallback)
 local n=tonumber(value)
 if not n or n~=n or n==math.huge or n==-math.huge then return fallback end
 return n
end
local function bounded(value)
 return math.max(-LIMIT,math.min(LIMIT,finite(value,0)))
end
function M.advance(particle,dt)
 if type(particle)~="table" then return false end
 local step=math.max(0,math.min(1,finite(dt,0)))
 particle.x=bounded(finite(particle.x,0)+finite(particle.vx,0)*step)
 particle.y=bounded(finite(particle.y,0)+finite(particle.vy,0)*step)
 particle.life=math.max(0,finite(particle.life,0)-step)
 return particle.life>0
end
return M
