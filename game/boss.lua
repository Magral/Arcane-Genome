-- Генетические боссы с двумя фазами и биомными мутациями.
local combat=require "game.combat"
local biome=require "game.biome"
local M={}
local mutations={
 regrowth={name="Матриарх регенерации",color="verdant",regen=1.8,speed=0.92,damage=2.4},
 inferno={name="Пепельный колосс",color="ashen",regen=0.25,speed=1.08,damage=3.1},
 frost={name="Ледяной прародитель",color="glacial",regen=0.6,speed=0.82,damage=2.2},
 storm={name="Грозовой архонт",color="storm",regen=0.4,speed=1.2,damage=2.7}
}
function M.catalog() return mutations end
function M.spawn(seed,level,biome_id)
 local mutation_id=biome.boss_mutation(biome_id)
 local mutation=mutations[mutation_id] or mutations.regrowth
 local hp=150+math.max(1,level)*18
 local enemy=combat.spawn(0,0,hp,26*mutation.speed,"boss")
 enemy.name=mutation.name
 enemy.mutation=mutation_id
 enemy.regen=mutation.regen
 enemy.boss_damage=mutation.damage
 enemy.attack_cooldown=2
 enemy.pulse_cooldown=3.5
 enemy.boss_phase=1
 enemy.seed=seed
 enemy.rewarded=false
 return enemy
end
function M.update(enemy,px,py,dt)
 if not enemy.alive then return 0 end
 enemy.phase=enemy.phase+dt
 if enemy.boss_phase==1 and enemy.hp<=enemy.max_hp*0.5 then
  enemy.boss_phase=2
  enemy.speed=enemy.speed*1.28
  enemy.pulse_cooldown=1.2
 end
 if enemy.regen>0 and enemy.boss_phase==1 then enemy.hp=math.min(enemy.max_hp,enemy.hp+enemy.regen*dt) end
 local dx,dy=px-enemy.x,py-enemy.y
 local dist=math.sqrt(dx*dx+dy*dy)
 local desired=enemy.boss_phase==2 and 78 or 100
 if dist>desired and dist>0.001 then
  local step=math.min(dist-desired,enemy.speed*dt)
  enemy.x=enemy.x+dx/dist*step;enemy.y=enemy.y+dy/dist*step
 end
 enemy.attack_cooldown=math.max(0,enemy.attack_cooldown-dt)
 enemy.pulse_cooldown=math.max(0,enemy.pulse_cooldown-dt)
 if dist<54 and enemy.attack_cooldown<=0 then
  enemy.attack_cooldown=enemy.boss_phase==2 and 0.7 or 1.1
  return enemy.boss_damage*(enemy.boss_phase==2 and 1.35 or 1)
 end
 if enemy.pulse_cooldown<=0 and dist<260 then
  enemy.pulse_cooldown=enemy.boss_phase==2 and 2.0 or 3.5
  return enemy.boss_damage*(enemy.boss_phase==2 and 1.15 or 0.7)
 end
 return 0
end
function M.damage_multiplier(enemy)
 return enemy.boss_phase==2 and 0.88 or 1
end
return M
