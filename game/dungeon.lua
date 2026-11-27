local M={}
local biomes={"verdant","ashen","glacial","storm"}
local rooms={
 {id="sanctuary",name="Генетическое святилище",enemy_hp=0.92,enemy_speed=0.9,reward=1.35,kind="rest"},
 {id="nest",name="Гнездо мутаций",enemy_hp=1.18,enemy_speed=1.08,reward=1.2,kind="combat"},
 {id="rift",name="Разлом стихий",enemy_hp=1.0,enemy_speed=1.0,reward=1.65,kind="elite"},
 {id="vault",name="Забытое хранилище",enemy_hp=0.96,enemy_speed=0.94,reward=1.9,kind="treasure"}
}
local function rng(seed) local s=(math.floor(seed)*69621)%2147483647;if s<=0 then s=s+2147483646 end;return function() s=s*16807%2147483647;return s/2147483647 end end
function M.generate(seed,length)
 local random=rng(seed);local route={}
 for i=1,(length or 8) do
  local room=rooms[math.floor(random()*#rooms)+1];local biome=biomes[math.floor(random()*#biomes)+1]
  local branches={}
  for j=1,2 do branches[j]=rooms[math.floor(random()*#rooms)+1].id end
  route[i]={index=i,id=room.id,name=room.name,kind=room.kind,biome=biome,enemy_hp=room.enemy_hp,enemy_speed=room.enemy_speed,reward=room.reward,branches=branches,seed=math.floor(random()*2147483646)+1}
 end
 return route
end
function M.current(route,index) return route and route[math.max(1,math.min(#route,index or 1))] or nil end
function M.advance(route,index,choice)
 if not route or index>=#route then return index or 1,false end
 local next_index=(index or 1)+1
 if choice==1 or choice==2 then
  local wanted=route[index or 1] and route[index or 1].branches[choice]
  if wanted then for i=next_index,#route do if route[i].id==wanted then next_index=i;break end end end
 end
 return math.min(#route,next_index),true
end
function M.room_stats(room) if not room then return {enemy_hp=1,enemy_speed=1,reward=1} end;return {enemy_hp=room.enemy_hp,enemy_speed=room.enemy_speed,reward=room.reward} end
return M
