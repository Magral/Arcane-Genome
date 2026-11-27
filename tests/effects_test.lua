local effects=require "game.effects"
local enemy={}
effects.apply(enemy,"burn",3,2)
effects.apply(enemy,"chain",2,0.25)
local total,burn,chain=effects.update(enemy,0.01)
assert(total==5 and burn==3 and chain==2,"Burn and chain damage must be independently reported")
local slow={}
effects.apply(slow,"freeze",nil,1.5)
assert(effects.speed_multiplier(slow)==0.35)
effects.update(slow,2)
assert(effects.speed_multiplier(slow)==1)
print("OK: independent burn/chain damage and freeze lifecycle")
