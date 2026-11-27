-- Процедурная геометрия комнат, маршруты и контентные точки.
local M={}
local TILE=64
local W,H=17,13
local biomes={"verdant","ashen","glacial","storm"}
local templates={
 {id="sanctuary",name="Генетическое святилище",enemy_hp=0.92,enemy_speed=0.9,reward=1.35,kind="rest"},
 {id="nest",name="Гнездо мутаций",enemy_hp=1.18,enemy_speed=1.08,reward=1.2,kind="combat"},
 {id="rift",name="Разлом стихий",enemy_hp=1.0,enemy_speed=1.0,reward=1.65,kind="elite"},
 {id="vault",name="Забытое хранилище",enemy_hp=0.96,enemy_speed=0.94,reward=1.9,kind="treasure"}
}
local function rng(seed)
 local s=(math.floor(seed)*69621)%2147483647
 if s<=0 then s=s+2147483646 end
 return function() s=s*16807%2147483647;return s/2147483647 end
end
local function inside(room,x,y) return x>=1 and y>=1 and x<=room.width and y<=room.height end
local function cell(room,x,y) return inside(room,x,y) and room.grid[y][x] or 1 end
local function carve(room,x,y) if inside(room,x,y) then room.grid[y][x]=0 end end
local function reachable(room,sx,sy)
 local queue={{sx,sy}};local seen={[sy..":"..sx]=true};local head=1
 while head<=#queue do
  local p=queue[head];head=head+1
  for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
   local x,y=p[1]+d[1],p[2]+d[2];local key=y..":"..x
   if inside(room,x,y) and cell(room,x,y)==0 and not seen[key] then seen[key]=true;queue[#queue+1]={x,y} end
  end
 end
 return seen
end
local function place_point(room,random,kind,occupied)
 for attempt=1,100 do
  local x=3+math.floor(random()*(room.width-4));local y=3+math.floor(random()*(room.height-4))
  local key=x..":"..y
  if cell(room,x,y)==0 and not occupied[key] and math.abs(x-room.cx)+math.abs(y-room.cy)>3 then
   occupied[key]=true
   return {id=kind,x=(x-room.cx)*TILE,y=(y-room.cy)*TILE,cell_x=x,cell_y=y,kind=kind,claimed=false}
  end
 end
 return nil
end
local function layout(seed,template)
 local random=rng(seed);local room={width=W,height=H,cx=math.floor(W/2)+1,cy=math.floor(H/2)+1,grid={},obstacles={},doors={},points={},secret=nil,seed=seed}
 for y=1,H do room.grid[y]={};for x=1,W do room.grid[y][x]=(x==1 or y==1 or x==W or y==H) and 1 or 0 end end
 -- Central corridors and a guaranteed clear spawn-to-exit spine.
 for x=2,W-1 do carve(room,x,room.cy) end
 for y=2,H-1 do carve(room,room.cx,y) end
 -- Deterministic obstacle clusters; never block the central cross.
 for y=2,H-1 do for x=2,W-1 do
  if math.abs(x-room.cx)>2 and math.abs(y-room.cy)>1 and random()<0.16 then room.grid[y][x]=2 end
 end end
 -- Ensure every floor region remains reachable; isolated pockets become walls.
 local seen=reachable(room,room.cx,room.cy)
 for y=2,H-1 do for x=2,W-1 do
  if room.grid[y][x]==0 and not seen[y..":"..x] then room.grid[y][x]=1 end
 end end
 -- Carve four door approaches and perimeter openings.
 room.doors={{x=room.cx,y=1,side="north"},{x=W,y=room.cy,side="east"},{x=room.cx,y=H,side="south"},{x=1,y=room.cy,side="west"}}
 for _,door in ipairs(room.doors) do
  if door.side=="north" then carve(room,room.cx,2)
  elseif door.side=="south" then carve(room,room.cx,H-1)
  elseif door.side=="east" then carve(room,W-1,room.cy)
  else carve(room,2,room.cy) end
 end
 -- Convert blocked cells to explicit collision rectangles.
 for y=2,H-1 do for x=2,W-1 do if room.grid[y][x]==2 then
  room.obstacles[#room.obstacles+1]={x=(x-room.cx)*TILE,y=(y-room.cy)*TILE,w=TILE*0.82,h=TILE*0.82}
 end end end
 local occupied={[room.cx..":"..room.cy]=true}
 room.points[#room.points+1]={id="exit",kind="exit",x=0,y=0,claimed=false}
 local chest=place_point(room,random,"chest",occupied);if chest then room.points[#room.points+1]=chest end
 local event=place_point(room,random,"event",occupied);if event then room.points[#room.points+1]=event end
 if random()<0.28 then
  local secret=place_point(room,random,"secret",occupied)
  if secret then room.secret=secret;room.secret.discovered=false end
 end
 room.event_id=({"gene_surge","cache","ambush","healing_spring"})[math.floor(random()*4)+1]
 room.event_seed=math.floor(random()*2147483646)+1
 room.width_units=(W-2)*TILE;room.height_units=(H-2)*TILE
 return room
end
function M.generate(seed,length)
 local random=rng(seed);local route={}
 for i=1,(length or 8) do
  local template=templates[math.floor(random()*#templates)+1]
  local biome=biomes[math.floor(random()*#biomes)+1]
  local room_seed=math.floor(random()*2147483646)+1
  local room=layout(room_seed,template)
  local branches={}
  for j=1,2 do branches[j]=templates[math.floor(random()*#templates)+1].id end
  route[i]={index=i,id=template.id,name=template.name,kind=template.kind,biome=biome,enemy_hp=template.enemy_hp,enemy_speed=template.enemy_speed,reward=template.reward,branches=branches,seed=room_seed,layout=room,event_id=room.event_id}
 end
 return route
end
function M.current(route,index) return route and route[math.max(1,math.min(#route,index or 1))] or nil end
function M.advance(route,index,choice)
 if not route or (index or 1)>=#route then return index or 1,false end
 local current=route[index or 1];local wanted=current and current.branches and current.branches[choice]
 if not wanted then return index or 1,false end
 local next_index=(index or 1)+1
 for i=next_index,#route do if route[i].id==wanted then next_index=i;break end end
 return math.min(#route,next_index),true
end
function M.room_stats(room)
 if not room then return {enemy_hp=1,enemy_speed=1,reward=1} end
 return {enemy_hp=room.enemy_hp or 1,enemy_speed=room.enemy_speed or 1,reward=room.reward or 1}
end
function M.is_walkable(room,x,y,radius)
 local layout=room and (room.layout or room)
 if not layout then return true end
 radius=radius or 12
 local points={{x-radius,y-radius},{x+radius,y-radius},{x-radius,y+radius},{x+radius,y+radius}}
 for _,p in ipairs(points) do
  local gx=math.floor(p[1]/TILE+layout.cx+0.5)
  local gy=math.floor(p[2]/TILE+layout.cy+0.5)
  if cell(layout,gx,gy)~=0 then return false end
 end
 return true
end
function M.move(room,x,y,dx,dy,radius)
 local nx,ny=x+dx,y+dy
 if M.is_walkable(room,nx,y,radius) then x=nx end
 if M.is_walkable(room,x,ny,radius) then y=ny end
 return x,y
end
function M.reveal_secret(room,x,y,radius)
 local layout=room and (room.layout or room);local secret=layout and layout.secret
 if not secret or secret.discovered then return false end
 local dx,dy=x-secret.x,y-secret.y
 if dx*dx+dy*dy<=(radius or 48)^2 then secret.discovered=true;return true end
 return false
end
function M.claim_point(room,kind,x,y,radius)
 local layout=room and (room.layout or room);if not layout then return nil end
 for _,point in ipairs(layout.points or {}) do
  if point.kind==kind and not point.claimed then
   local dx,dy=x-point.x,y-point.y
   if dx*dx+dy*dy<=(radius or 42)^2 then point.claimed=true;return point end
  end
 end
 return nil
end
function M.claim_secret(room,x,y,radius)
 local layout=room and (room.layout or room);local point=layout and layout.secret
 if point and point.discovered and not point.claimed then
  local dx,dy=x-point.x,y-point.y
  if dx*dx+dy*dy<=(radius or 42)^2 then point.claimed=true;return point end
 end
 return nil
end
function M.point_positions(room)
 local layout=room and (room.layout or room);return layout and layout.points or {}
end
function M.tile_size() return TILE end
return M
