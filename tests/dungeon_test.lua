local dungeon=require "game.dungeon"
local function reachable_count(room)
 local g=room.layout;local queue={{g.cx,g.cy}};local seen={[g.cy..":"..g.cx]=true};local head=1
 while head<=#queue do
  local p=queue[head];head=head+1
  for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
   local x,y=p[1]+d[1],p[2]+d[2];local key=y..":"..x
   if x>=1 and y>=1 and x<=g.width and y<=g.height and g.grid[y][x]==0 and not seen[key] then seen[key]=true;queue[#queue+1]={x,y} end
  end
 end
 local count=0;for y=1,g.height do for x=1,g.width do if g.grid[y][x]==0 then count=count+1;assert(seen[y..":"..x],"Every floor tile must be reachable") end end end
 return count
end
for seed=1,300 do
 local a=dungeon.generate(seed,8);local b=dungeon.generate(seed,8)
 assert(#a==8 and #b==8)
 for i=1,8 do
  assert(a[i].id==b[i].id and a[i].biome==b[i].biome and a[i].seed==b[i].seed,"Seed must reproduce route")
  assert(a[i].layout.width==17 and a[i].layout.height==13)
  assert(#a[i].layout.obstacles>0,"Rooms must contain physical obstacles")
  assert(#a[i].layout.doors==4)
  assert(reachable_count(a[i])>45)
  assert(dungeon.is_walkable(a[i],0,0,12),"Spawn must be walkable")
  assert(a[i].branches[1]~=a[i].branches[2],"Branch choices must differ")
  assert(a[i].event_id)
  local chest=false;for _,p in ipairs(a[i].layout.points) do if p.kind=="chest" then chest=true end end
  assert(chest,"Every room must contain a chest")
 end
 local room=a[1];local opts=dungeon.branch_options(room);assert(#opts==2)
 local index,ok=dungeon.advance(a,1,1);assert(ok and index==2 and a[2].id==opts[1],"Choice 1 must determine next room")
 local before=a[2].seed
 local c=dungeon.generate(seed,8);local idx,ok2=dungeon.advance(c,1,2)
 assert(ok2 and idx==2 and c[2].id==c[1].branches[2],"Choice 2 must determine next room")
 assert(c[2].id~=a[2].id,"Distinct branch choices must lead to distinct room types")
 local next1=dungeon.nearest_walkable(room,900,700)
 local nx,ny=dungeon.nearest_walkable(room,900,700)
 assert(dungeon.is_walkable(room,nx,ny,12),"Spawn resolver must find safe tile")
 local movedx,movedy=dungeon.move(room,0,0,1000,0,12)
 assert(dungeon.is_walkable(room,movedx,movedy,12),"Collision solver must keep player inside room")
 local secret=room.layout.secret
 if secret then
  assert(not secret.discovered)
  assert(dungeon.reveal_secret(room,secret.x,secret.y,96))
  assert(secret.discovered)
  local chamber,portal=dungeon.enter_secret(room,secret.x,secret.y,32)
  assert(chamber and portal==secret and chamber.width==17 and #chamber.obstacles>0,"Secret must open its own physical chamber")
  assert(chamber.secret==nil,"Secret chambers must not recursively spawn more secret rooms")
  local chamber_chest;for _,point in ipairs(chamber.points) do if point.kind=="chest" then chamber_chest=point end end
  local secret_chest=dungeon.claim_point({layout=chamber},"chest",chamber_chest.x,chamber_chest.y,32)
  assert(secret_chest and secret_chest.kind=="chest")
  assert(dungeon.leave_secret(room),"Leaving the secret chamber must claim its one-time reward")
  assert(not dungeon.leave_secret(room),"Secret chamber reward cannot be claimed twice")
 end
 local chest_point;for _,point in ipairs(room.layout.points) do if point.kind=="chest" then chest_point=point end end
 local chest=dungeon.claim_point(room,"chest",chest_point.x,chest_point.y,32)
 assert(chest and chest.kind=="chest")
 assert(not dungeon.claim_point(room,"chest",chest.x,chest.y,32),"Chest reward is one-time")
 local event_point;for _,point in ipairs(room.layout.points) do if point.kind=="event" then event_point=point end end
 local event=dungeon.claim_point(room,"event",event_point.x,event_point.y,32)
 assert(event and event.kind=="event")
end
local previous=dungeon.long_run_scale(0,1)
local mid=dungeon.long_run_scale(250,10)
local late=dungeon.long_run_scale(10000,50)
assert(previous.hp==1 and mid.hp>previous.hp and late.hp==2.2)
assert(mid.damage>previous.damage and late.damage==1.65)
assert(late.speed==1.28 and late.reward==1.35)
for kills=0,10000,25 do
 local scale=dungeon.long_run_scale(kills,math.max(1,math.floor(kills/10)))
 assert(scale.hp>=1 and scale.hp<=2.2 and scale.damage>=1 and scale.damage<=1.65)
 assert(scale.speed>=1 and scale.speed<=1.28 and scale.reward>=1 and scale.reward<=1.35)
end
local last,advanced=dungeon.advance(a,8,1);assert(not advanced and last==8)
print("OK: 2400 deterministic physical rooms, connected floor plans, collisions, interactive branches, secret chambers, chests, events and long-run scaling")

local count=0
for seed=1,300 do
 local room=dungeon.generate(seed,8)[1]
 if room.layout.hazard then
  count=count+1
  local t=(0.9-room.layout.hazard.phase)%3
  local h=dungeon.hazard_state(room,t)
  assert(h.active and dungeon.hazard_hit(room,t,h.x,h.y)==5)
  assert(dungeon.hazard_hit(room,t,h.x+100,h.y)==0)
  local w=dungeon.hazard_state(room,(0.2-room.layout.hazard.phase)%3)
  assert(w.warning and not w.active)
 end
end
assert(count>250)
print("OK: 300 seeded hazard timing and damage scenarios")

local mechanisms=0
for seed=1,300 do
 local room=dungeon.generate(seed,8)[1]
 local g=room.layout
 if g.blocker and g.mechanism then
  mechanisms=mechanisms+1
  local b=dungeon.blocker_state(room,0)
  assert(b and b.radius==18)
  assert(dungeon.blocker_state(room,1).x~=b.x)
  local x,y=dungeon.move_dynamic(room,0,b.x-25,b.y,10,0,12)
  assert(x==b.x-25 and y==b.y)
  assert(dungeon.claim_point(room,"mechanism",g.mechanism.x,g.mechanism.y,30))
  assert(not dungeon.blocker_state(room,0))
  assert(not dungeon.hazard_state(room,0))
  assert(not dungeon.claim_point(room,"mechanism",g.mechanism.x,g.mechanism.y,30))
 end
end
assert(mechanisms>250)
print("OK: 300 moving blocker and mechanism scenarios")
