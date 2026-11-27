local dungeon=require "game.dungeon"
local last={hp=1,damage=1,speed=1,reward=1}
for kills=0,20000,10 do
 local scale=dungeon.long_run_scale(kills,math.max(1,math.floor(kills/8)))
 assert(scale.hp>=last.hp and scale.damage>=last.damage and scale.speed>=last.speed and scale.reward>=last.reward)
 assert(scale.hp<=2.2 and scale.damage<=1.65 and scale.speed<=1.28 and scale.reward<=1.35)
 last=scale
end
local early=dungeon.long_run_scale(0,1)
local mid=dungeon.long_run_scale(500,50)
local late=dungeon.long_run_scale(20000,100)
assert(early.hp==1 and mid.hp>1 and late.hp==2.2)
assert(mid.damage>1 and late.damage==1.65)
assert(late.speed==1.28 and late.reward==1.35)
print("OK: monotonic long-run difficulty and reward curve through 20k kills")
