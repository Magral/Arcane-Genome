local dungeon=require "game.dungeon"
local a=dungeon.generate(7788,8);local b=dungeon.generate(7788,8)
assert(#a==8 and #b==8)
for i=1,8 do
 assert(a[i].id==b[i].id and a[i].biome==b[i].biome and a[i].seed==b[i].seed,"Route generation must be deterministic")
 assert(a[i].branches[1] and a[i].branches[2] and a[i].enemy_hp>=0.9 and a[i].enemy_hp<=1.2)
 local stats=dungeon.room_stats(a[i]);assert(stats.reward>=1 and stats.reward<=2)
end
local index,ok=dungeon.advance(a,1,1);assert(ok and index>=2 and index<=8)
local current=dungeon.current(a,index);assert(current and current.name and current.biome)
local last,advanced=dungeon.advance(a,8,2);assert(not advanced and last==8)
print("OK: deterministic eight-room routes, branching, room modifiers and route bounds")
