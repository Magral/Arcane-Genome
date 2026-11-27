local pmod=require "game.progression"
local effects=require "game.effects"
local loot=require "game.loot"
local p=pmod.new(77)
assert(pmod.add_xp(p,10) and p.level==2 and p.next_xp>10)
local a=pmod.roll_choices(p);local b=pmod.roll_choices(p);assert(#a==3 and a[1].id==b[1].id)
local player={hp=70,max_hp=100};assert(pmod.choose(p,1,player));assert(not pmod.choose(p,9,player))
pmod.add_materials(p,2);assert(p.materials==2)
local enemy={hp=20,speed=10};effects.apply(enemy,"burn",2,2);effects.apply(enemy,"freeze",nil,1)
assert(effects.speed_multiplier(enemy)==0.35);assert(effects.update(enemy,0.1)==2)
effects.update(enemy,1.1);assert(effects.speed_multiplier(enemy)==1)
effects.apply(enemy,"chain",4);assert(effects.update(enemy,0.01)==4)
assert(loot.drop(123,"elite",0).xp==8)
print("OK: XP, level-up choices, materials, status effects and loot")
