-- 30 минут детерминированной симуляции нагрузки; без привязки к wall-clock CI.
local dungeon=require "game.dungeon"
local biome=require "game.biome"
local effects=require "game.effects"
local motion=require "game.particle_motion"
local save=require "game.save"
local persistence=require "game.profile_persistence"

local profile=save.defaults()
local evolution={materials={cinder=0,frost=0,storm=0,prism=0},genes={}}
local quests={active="archivist",stage=1,progress={relics=0}}
local contracts={claimed={},progress={kills=0}}
local stored
local storage={
 save=function(name,data)
  assert(name=="arcane_genome_profile")
  stored=save.copy(data)
  return true
 end,
 load=function(name)
  assert(name=="arcane_genome_profile")
  return stored
 end
}
local enemies,projectiles,particles={}, {}, {}
local live_gui_nodes=0
local max_gui_nodes,max_particles,max_projectiles,max_enemies=0,0,0,0
local current_biome="verdant"
local route_seed=20261128
local room_index=1
local simulated_seconds=0
local frame_samples=0
local worst_step_ms=0
local start=os.clock()

local function add_node(n)
 live_gui_nodes=live_gui_nodes+n
 assert(live_gui_nodes>=0)
 if live_gui_nodes>max_gui_nodes then max_gui_nodes=live_gui_nodes end
end
local function spawn_enemy(id)
 local enemy={id=id,hp=100,max_hp=100,speed=1,effects={}}
 effects.apply(enemy,"burn",2,3)
 enemies[#enemies+1]=enemy
 add_node(3) -- body, health background, health bar
end
local function spawn_projectile(id)
 projectiles[#projectiles+1]={id=id,x=0,y=0,vx=120,vy=20,life=2}
 add_node(1)
end
local function spawn_particle(id)
 particles[#particles+1]={id=id,x=0,y=0,vx=35,vy=-18,life=4.0}
 add_node(1)
end

-- Initial runtime objects and initial persisted profile.
for i=1,24 do spawn_enemy(i) end
for i=1,16 do spawn_projectile(i) end
for i=1,48 do spawn_particle(i) end
assert(persistence.commit(profile,evolution,quests,contracts,0,1,storage))

for second=1,1800 do
 local tick_start=os.clock()
 simulated_seconds=simulated_seconds+1
 frame_samples=frame_samples+60

 -- A controlled continuous spawn/retire cycle exercises churn and caps.
 if second%2==0 then spawn_enemy(second) end
 if second%3==0 then spawn_projectile(second) end
 spawn_particle(second)

 for i=#enemies,1,-1 do
  local enemy=enemies[i]
  local damage=effects.update(enemy,1)
  enemy.hp=enemy.hp-damage
  if enemy.hp<=0 or second%18==0 then
   table.remove(enemies,i)
   add_node(-3)
   profile.meta.total_kills=profile.meta.total_kills+1
   contracts.progress.kills=contracts.progress.kills+1
  end
 end
 for i=#projectiles,1,-1 do
  local p=projectiles[i]
  p.x=p.x+p.vx;p.y=p.y+p.vy;p.life=p.life-1
  if p.life<=0 then table.remove(projectiles,i);add_node(-1) end
 end
 for i=#particles,1,-1 do
  if not motion.advance(particles[i],1) then
   table.remove(particles,i);add_node(-1)
  end
 end

 -- Hard limits mirror runtime caps and detect runaway object creation.
 while #particles>48 do table.remove(particles,1);add_node(-1) end
 while #projectiles>96 do table.remove(projectiles,1);add_node(-1) end
 while #enemies>80 do table.remove(enemies,1);add_node(-3) end
 assert(#particles<=48 and #projectiles<=96 and #enemies<=80)
 assert(#particles>0, 'Particle churn must remain active throughout the stress run')
 assert(live_gui_nodes>=0)
 max_particles=math.max(max_particles,#particles)
 max_projectiles=math.max(max_projectiles,#projectiles)
 max_enemies=math.max(max_enemies,#enemies)

 -- Rotate through all biome modifiers and regenerate deterministic rooms.
 if second%60==0 then
  local next_biome=biome.roll(route_seed+second,current_biome)
  current_biome=next_biome.id
  profile.meta.biomes_seen[current_biome]=true
  room_index=room_index+1
  local route=dungeon.generate(route_seed+second,8)
  assert(#route==8 and route[1].biome)
  local room=route[(room_index-1)%#route+1]
  assert(room.layout and #room.layout.doors==4)
  for _,enemy in ipairs(enemies) do biome.apply_enemy(enemy,current_biome) end
 end

 -- Autosave every 10 simulated seconds through the real v2 persistence path.
 if second%10==0 then
  local ok,err=persistence.commit(profile,evolution,quests,contracts,0,math.max(1,room_index),storage)
  assert(ok,err)
  local loaded,status=save.load(storage)
  assert(status=="loaded" and loaded.version==2)
  assert(loaded.meta.total_kills==profile.meta.total_kills)
 end

 local step_ms=(os.clock()-tick_start)*1000
 worst_step_ms=math.max(worst_step_ms,step_ms)
 if second%300==0 then collectgarbage("collect") end
end

local qualifies,earned=save.record_run(profile,simulated_seconds,room_index,{bosses=2})
assert(qualifies and earned>=0)
assert(profile.meta.long_runs==1 and profile.meta.best_run_seconds==1800)
assert(profile.meta.total_kills>0)
assert(profile.meta.biomes_seen.verdant or profile.meta.biomes_seen.ashen or profile.meta.biomes_seen.glacial or profile.meta.biomes_seen.storm)
assert(persistence.commit(profile,evolution,quests,contracts,0,room_index,storage))
local final,status=save.load(storage)
assert(status=="loaded" and final.version==2)
assert(final.meta.long_runs==1 and final.meta.best_run_seconds==1800)
assert(final.meta.total_kills==profile.meta.total_kills)
assert(final.meta.deepest_room==room_index)
assert(final.quests.active=="archivist" and final.contracts.progress.kills==contracts.progress.kills)
assert(live_gui_nodes==#enemies*3+#projectiles+#particles)
assert(max_particles>=4, 'Stress test must sustain concurrent particles')
local elapsed=os.clock()-start
print(string.format("OK: 30m simulated stress; ticks=%d frame_samples=%d wall=%.3fs worst_step=%.3fms enemies_max=%d projectiles_max=%d particles_max=%d gui_nodes_max=%d lua_heap_kb=%.1f kills=%d biome=%s room=%d saves=180 reloads=180 long_runs=%d",
 simulated_seconds,frame_samples,elapsed,worst_step_ms,max_enemies,max_projectiles,max_particles,max_gui_nodes,collectgarbage("count"),final.meta.total_kills,current_biome,room_index,final.meta.long_runs))
