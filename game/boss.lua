-- Генетические боссы: уникальные телеграфируемые атаки и фазовые способности.
local combat=require "game.combat"
local biome=require "game.biome"
local M={}
local mutations={
 regrowth={name="Матриарх регенерации",color="verdant",regen=1.8,speed=0.92,damage=2.4,attack="roots"},
 inferno={name="Пепельный колосс",color="ashen",regen=0.25,speed=1.08,damage=3.1,attack="eruption"},
 frost={name="Ледяной прародитель",color="glacial",regen=0.6,speed=0.82,damage=2.2,attack="shatter"},
 storm={name="Грозовой архонт",color="storm",regen=0.4,speed=1.2,damage=2.7,attack="cross"}
}
local function distance(x1,y1,x2,y2) local x,y=x1-x2,y1-y2;return math.sqrt(x*x+y*y) end
local function attack_shape(id,enemy,px,py)
 if id=="roots" then return {kind="circle",x=px,y=py,radius=62,duration=1.05}
 elseif id=="eruption" then return {kind="circle",x=enemy.x,y=enemy.y,radius=112,duration=0.9}
 elseif id=="shatter" then return {kind="circle",x=enemy.x,y=enemy.y,radius=155,duration=1.2}
 end
 return {kind="cross",x=px,y=py,radius=190,half_width=24,duration=1.0}
end
function M.catalog() return mutations end
function M.spawn(seed,level,biome_id)
 local mutation_id=biome.boss_mutation(biome_id)
 local mutation=mutations[mutation_id] or mutations.regrowth
 local hp=150+math.max(1,level)*18
 local enemy=combat.spawn(0,0,hp,26*mutation.speed,"boss")
 enemy.name=mutation.name;enemy.mutation=mutation_id;enemy.regen=mutation.regen
 enemy.boss_damage=mutation.damage;enemy.attack_cooldown=1.8;enemy.special_cooldown=3.2
 enemy.boss_phase=1;enemy.seed=seed;enemy.rewarded=false;enemy.telegraph=nil
 return enemy
end
local function in_attack(shape,px,py)
 if shape.kind=="cross" then
  return math.abs(px-shape.x)<=shape.half_width or math.abs(py-shape.y)<=shape.half_width
 end
 return distance(px,py,shape.x,shape.y)<=shape.radius
end
function M.update(enemy,px,py,dt)
 if not enemy.alive then return 0,nil end
 enemy.phase=enemy.phase+dt
 if enemy.boss_phase==1 and enemy.hp<=enemy.max_hp*0.5 then
  enemy.boss_phase=2;enemy.speed=enemy.speed*1.28
  enemy.special_cooldown=0.7
 end
 if enemy.regen>0 and enemy.boss_phase==1 then enemy.hp=math.min(enemy.max_hp,enemy.hp+enemy.regen*dt) end
 local dx,dy=px-enemy.x,py-enemy.y;local dist=math.sqrt(dx*dx+dy*dy)
 local desired=enemy.boss_phase==2 and 78 or 100
 if dist>desired and dist>0.001 then
  local step=math.min(dist-desired,enemy.speed*dt)
  enemy.x=enemy.x+dx/dist*step;enemy.y=enemy.y+dy/dist*step
 end
 enemy.attack_cooldown=math.max(0,enemy.attack_cooldown-dt)
 enemy.special_cooldown=math.max(0,enemy.special_cooldown-dt)
 local event=nil
 if enemy.telegraph then
  enemy.telegraph.remaining=enemy.telegraph.remaining-dt
  if enemy.telegraph.remaining<=0 then
   local shape=enemy.telegraph
   local hit=in_attack(shape,px,py) and enemy.boss_damage*(enemy.boss_phase==2 and 1.2 or 0.8) or 0
   enemy.telegraph=nil
   return hit,{kind="resolve",attack=shape.attack,hit=hit>0}
  end
 elseif enemy.special_cooldown<=0 then
  local shape=attack_shape(enemy.mutation,enemy,px,py)
  shape.attack=mutations[enemy.mutation].attack
  shape.remaining=shape.duration
  enemy.telegraph=shape
  enemy.special_cooldown=enemy.boss_phase==2 and 3.0 or 4.8
  event={kind="telegraph",shape=shape,attack=shape.attack}
 end
 if dist<54 and enemy.attack_cooldown<=0 then
  enemy.attack_cooldown=enemy.boss_phase==2 and 0.8 or 1.25
  return enemy.boss_damage*(enemy.boss_phase==2 and 1.25 or 1),event
 end
 return 0,event
end
function M.damage_multiplier(enemy) return enemy.boss_phase==2 and 0.88 or 1 end
function M.attack_shape(enemy) return enemy.telegraph end
return M
