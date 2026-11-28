local motion=require "game.particle_motion"
local p={x=10,y=-4,vx=120,vy=-30,life=0.5}
assert(motion.advance(p,0.25))
assert(math.abs(p.x-40)<0.0001 and math.abs(p.y+11.5)<0.0001)
assert(math.abs(p.life-0.25)<0.0001)
assert(not motion.advance(p,0.3))
assert(math.abs(p.x-76)<0.0001 and math.abs(p.y+20.5)<0.0001)
local invalid={x=1,y=2,vx=10,vy=10,life=1}
assert(motion.advance(invalid,0/0))
assert(invalid.x==1 and invalid.y==2 and invalid.life==1)
print("OK: deterministic particle motion and lifetime without GUI position reads")
