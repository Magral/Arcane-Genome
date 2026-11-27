-- Процедурная геометрия комнат, маршруты и контентные точки.
local M={}
local TILE=64
local W,H=17,13
local biomes={"verdant","ashen","glacial","storm"}
local templates={
 {id="sanctuary",name="Генетическое святилище",enemy_hp=0.92,enemy_speed=0.9,reward=1.35,kind="rest"},
 {id="nest",name="Гнездо мутаций",enemy_hp=1.18,enemy_speed=1.08,reward=1.2,kind="combat"},
 {id="rift",name="Разлом стихий",enemy_hp=1.0,enemy_speed=1.0,reward=1.65,kind="elite"},
 {id="vault",name="Забытое хранилище",enemy_hp=0.96,enemy_speed=0.94,reward=1.9,kind="treasure"},
 {id="genesis_sanctum",name="Святилище первородного генома",enemy_hp=1.55,enemy_speed=1.15,reward=2.5,kind="boss"}
}
local template_by_id={}
for _,entry in ipairs(templates) do template_by_id[entry.id]=entry end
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
local function layout(seed,template,no_secret,biome,npc_id)
 local random=rng(seed);local room={width=W,height=H,cx=math.floor(W/2)+1,cy=math.floor(H/2)+1,grid={},obstacles={},doors={},points={},secret=nil,seed=seed}
 for y=1,H do room.grid[y]={};for x=1,W do room.grid[y][x]=(x==1 or y==1 or x==W or y==H) and 1 or 0 end end
 -- Central corridors and a guaranteed clear spawn-to-exit spine.
 for x=2,W-1 do carve(room,x,room.cy) end
 for y=2,H-1 do carve(room,room.cx,y) end
 -- Deterministic obstacle clusters; never block the central cross.
 for y=2,H-1 do for x=2,W-1 do
  if math.abs(x-room.cx)>2 and math.abs(y-room.cy)>1 and (random()<0.09 or (biome=="verdant" and x%4==0 and y%3==0) or (biome=="ashen" and y%4==0 and x%3~=0) or (biome=="glacial" and x%4==0 and y%3~=0) or (biome=="storm" and (x+y)%5==0)) then room.grid[y][x]=2 end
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
 -- Build visible perimeter walls; door markers remain visually distinct while collision keeps the boundary closed.
 room.walls={}
 local door_cells={}
 for _,door in ipairs(room.doors) do door_cells[door.x..":"..door.y]=true end
 for x=1,W do
  for _,y in ipairs({1,H}) do if not door_cells[x..":"..y] then room.walls[#room.walls+1]={x=(x-room.cx)*TILE,y=(y-room.cy)*TILE} end end
 end
 for y=2,H-1 do
  for _,x in ipairs({1,W}) do if not door_cells[x..":"..y] then room.walls[#room.walls+1]={x=(x-room.cx)*TILE,y=(y-room.cy)*TILE} end end
 end
 -- Convert blocked cells to explicit collision rectangles.
 for y=2,H-1 do for x=2,W-1 do if room.grid[y][x]==2 then
  room.obstacles[#room.obstacles+1]={x=(x-room.cx)*TILE,y=(y-room.cy)*TILE,w=TILE*0.82,h=TILE*0.82}
 end end end
 local occupied={[room.cx..":"..room.cy]=true}
 room.points[#room.points+1]={id="exit",kind="exit",x=0,y=-(H-3)*TILE/2,claimed=false}
 local npc=place_point(room,random,"npc",occupied)
 if npc then npc.npc_id=npc_id or "archivist";room.points[#room.points+1]=npc end
 local chest=place_point(room,random,"chest",occupied);if chest then room.points[#room.points+1]=chest end
 local event=place_point(room,random,"event",occupied);if event then room.points[#room.points+1]=event end
 if not no_secret and random()<0.28 then
  local secret=place_point(room,random,"secret",occupied)
  if secret then
   room.secret=secret;room.secret.discovered=false;room.secret.entered=false;room.secret.claimed=false
   room.secret.chamber=layout((seed*48271+104729)%2147483647,template,true,biome)
  end
 end
 room.event_id=({"gene_surge","cache","ambush","healing_spring","merchant","altar","wanderer"})[math.floor(random()*7)+1]
 local hazard=place_point(room,random,"hazard",occupied)
 if hazard then hazard.phase=random()*6;hazard.period=3;hazard.damage=5;room.hazard=hazard end
 local mechanism=place_point(room,random,"mechanism",occupied)
 if mechanism then room.mechanism=mechanism;room.points[#room.points+1]=mechanism end
 local blocker=place_point(room,random,"blocker",occupied)
 if blocker then room.blocker=blocker end
 room.event_seed=math.floor(random()*2147483646)+1
 room.width_units=(W-2)*TILE;room.height_units=(H-2)*TILE
 return room
end
local function make_entry(template,index,seed,random)
 local biome=biomes[math.floor(random()*#biomes)+1]
 local room_seed=math.floor(random()*2147483646)+1
 local npc_id=index%2==0 and "scout" or "archivist"
 local room=layout(room_seed,template,false,biome,npc_id)
 local branches={}
 local first=math.floor(random()*#templates)+1
 local second=math.floor(random()*(#templates-1))+1
 if second>=first then second=second+1 end
 branches[1]=templates[first].id;branches[2]=templates[second].id
 return {index=index,id=template.id,name=template.name,kind=template.kind,biome=biome,enemy_hp=template.enemy_hp,enemy_speed=template.enemy_speed,reward=template.reward,branches=branches,seed=room_seed,layout=room,event_id=room.event_id,rare=template.id=="genesis_sanctum"}
end
function M.generate(seed,length)
 local random=rng(seed);local route={}
 for i=1,(length or 8) do
  local template=templates[math.floor(random()*#templates)+1]
  route[i]=make_entry(template,i,seed+i*7919,random)
 end
 return route
end
function M.current(route,index) return route and route[math.max(1,math.min(#route,index or 1))] or nil end
function M.advance(route,index,choice)
 index=index or 1
 if not route or (index>=#route and not route.endless) or (choice~=1 and choice~=2) then return index,false end
 local current=route[index];local wanted=current and current.branches and current.branches[choice]
 local next_index=index+1
 if not wanted or not template_by_id[wanted] then return index,false end
 -- The selected branch becomes the actual next room, not merely a label.
 if not route[next_index] or route[next_index].id~=wanted then
  local seed=(current.seed*48271+choice*104729+index*7919)%2147483647
  if seed<=0 then seed=seed+2147483646 end
  local random=rng(seed)
  route[next_index]=make_entry(template_by_id[wanted],next_index,seed,random)
 end
 return next_index,true
end
function M.long_run_scale(kills,level)
 local depth=math.max(0,math.floor((kills or 0)/25))
 local hp=math.min(2.2,1+depth*0.075)
 local damage=math.min(1.65,1+math.floor((kills or 0)/30)*0.055)
 local speed=math.min(1.28,1+depth*0.018)
 local reward=1+math.min(0.35,math.floor((kills or 0)/40)*0.05)
 return {hp=hp,damage=damage,speed=speed,reward=reward,level=math.max(1,level or 1)}
end
function M.nearest_walkable(room,x,y,max_radius)
 local layout=room and (room.layout or room)
 if not layout then return x,y end
 if M.is_walkable(layout,x,y,12) then return x,y end
 max_radius=max_radius or 8
 for radius=1,max_radius do
  for gx=-radius,radius do
   for _,gy in ipairs({-radius,radius}) do
    local px,py=(gx* TILE),(gy*TILE)
    if M.is_walkable(layout,px,py,12) then return px,py end
   end
  end
  for gy=-radius+1,radius-1 do
   for _,gx in ipairs({-radius,radius}) do
    local px,py=(gx*TILE),(gy*TILE)
    if M.is_walkable(layout,px,py,12) then return px,py end
   end
  end
 end
 return 0,0
end
function M.branch_options(room) return room and room.branches or {} end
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
function M.enter_secret(room,x,y,radius)
 local layout=room and (room.layout or room);local point=layout and layout.secret
 if point and point.discovered and not point.entered and not point.claimed then
  local dx,dy=x-point.x,y-point.y
  if dx*dx+dy*dy<=(radius or 42)^2 then point.entered=true;return point.chamber,point end
 end
 return nil
end
function M.leave_secret(room)
 local layout=room and (room.layout or room);local point=layout and layout.secret
 if not point or not point.entered then return false end
 point.entered=false;point.claimed=true;return true
end
function M.point_positions(room)
 local layout=room and (room.layout or room);return layout and layout.points or {}
end
function M.blocker_state(room,time)
 local g=room and (room.layout or room)
 if not g or not g.blocker or g.mechanism and g.mechanism.claimed then return nil end
 return {x=g.blocker.x+math.sin(time*1.2)*18,y=g.blocker.y,radius=18}
end
function M.move_dynamic(room,time,x,y,dx,dy,radius)
 local nx,ny=M.move(room,x,y,dx,dy,radius)
 local b=M.blocker_state(room,time)
 if b then
  local limit=(radius or 12)+b.radius
  local before=(x-b.x)^2+(y-b.y)^2
  local after=(nx-b.x)^2+(ny-b.y)^2
  if after<limit^2 and after<before then return x,y end
 end
 return nx,ny
end
function M.hazard_state(room,time)
 local g=room and (room.layout or room);local h=g and g.hazard
 if not h or g.mechanism and g.mechanism.claimed then return nil end
 local phase=(time+h.phase)%h.period
 return {x=h.x+math.sin(time*1.5+h.phase)*24,y=h.y,warning=phase<0.8,active=phase>=0.8 and phase<1.4,damage=h.damage}
end
function M.hazard_hit(room,time,x,y)
 local h=M.hazard_state(room,time)
 if h and h.active and (x-h.x)^2+(y-h.y)^2<32^2 then return h.damage end
 return 0
end
function M.tile_size() return TILE end
return M
