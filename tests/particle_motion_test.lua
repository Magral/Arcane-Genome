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
local malformed={x=0/0,y=math.huge,vx=math.huge,vy=-math.huge,life=math.huge}
assert(not motion.advance(malformed,math.huge))
assert(malformed.x==0 and malformed.y==0 and malformed.life==-1)
local negative={x=3,y=4,vx=5,vy=6,life=1}
assert(motion.advance(negative,-10))
assert(negative.x==3 and negative.y==4 and negative.life==1)
local stalled={x=0,y=0,vx=10,vy=10,life=2}
assert(motion.advance(stalled,10))
assert(stalled.x==10 and stalled.y==10 and stalled.life==1)
print("OK: deterministic particle motion, bounded delta and malformed numeric guards")
