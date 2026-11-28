-- Чистая математика движения частиц без чтения состояния GUI-узлов.
local M={}
function M.advance(particle,dt)
 if type(particle)~="table" then return false end
 local step=tonumber(dt) or 0
 if step~=step or step==math.huge or step==-math.huge or step<0 then step=0 end
 particle.x=(tonumber(particle.x) or 0)+(tonumber(particle.vx) or 0)*step
 particle.y=(tonumber(particle.y) or 0)+(tonumber(particle.vy) or 0)*step
 particle.life=(tonumber(particle.life) or 0)-step
 return particle.life>0
end
return M
