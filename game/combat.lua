-- AI противников, контактный бой и здоровье.
local M={}
function M.spawn(x,y,hp,speed,kind)
 return {x=x,y=y,hp=hp,max_hp=hp,speed=speed,kind=kind or "wisp",attack_cooldown=0,alive=true,phase=0}
end
function M.update_enemy(e,px,py,dt)
 if not e.alive then return 0 end
 local dx,dy=px-e.x,py-e.y
 local dist=math.sqrt(dx*dx+dy*dy)
 e.phase=e.phase+dt
 local desired=0
 if e.kind=="elite" then desired=58
 elseif e.kind=="stalker" then desired=12 end
 if dist>desired+1 and dist>0.001 then
  local step=math.min(dist-desired,e.speed*dt)
  local nx,ny=dx/dist,dy/dist
  if e.kind=="wisp" then
   local sway=math.sin(e.phase*2.5)*0.18
   nx,ny=nx-math.sin(e.phase)*sway,ny+math.cos(e.phase)*sway
  elseif e.kind=="stalker" then
   local orbit=math.sin(e.phase*4)*0.12
   nx,ny=nx-math.sin(e.phase)*orbit,ny+math.cos(e.phase)*orbit
  end
  local length=math.sqrt(nx*nx+ny*ny)
  e.x=e.x+nx/length*step;e.y=e.y+ny/length*step
 end
 e.attack_cooldown=math.max(0,e.attack_cooldown-dt)
 local range=e.kind=="elite" and 66 or 30
 if dist<range and e.attack_cooldown<=0 then
  e.attack_cooldown=e.kind=="elite" and 1.35 or e.kind=="stalker" and 0.65 or 0.9
  local damage=e.kind=="elite" and 2 or 1
  if e.mutation_damage then damage=damage*e.mutation_damage end
  if e.mutation_traits and e.mutation_traits.siphon then e.hp=math.min(e.max_hp,e.hp+1.5) end
  return damage
 end
 return 0
end
function M.damage(e,amount)
 if not e.alive then return false end
 local incoming=math.max(0,amount or 0)
 incoming=incoming*(1-(e.mutation_armor or (e.mutation_id=="armored" and 0.25 or 0)))
 e.hp=math.max(0,e.hp-incoming)
 if e.hp==0 then e.alive=false;return true end
 return false
end
return M
