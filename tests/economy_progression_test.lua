local loot=require "game.loot"
local evolution=require "game.evolution"
local function run_simulation(seed,runs)
 local inventory=evolution.new()
 local roll=seed*100000
 for run=1,runs do
  for kill=1,30 do
   local drop=loot.drop(roll+run*100+kill,"normal",0)
   if drop.item then evolution.add_item(inventory,drop.item) end
  end
  for boss=1,2 do
   local drop=loot.drop(roll+run*100+80+boss,"boss",0)
   if drop.item then evolution.add_item(inventory,drop.item) end
  end
 end
 local sets=evolution.set_bonuses(inventory)
 return (sets.pyre and 1 or 0)+(sets.glacial and 1 or 0)+(sets.tempest and 1 or 0),sets,inventory
end
local twenty_total,fifty_total=0,0
local twenty_complete,fifty_complete=0,0
for seed=1,120 do
 local count20,sets20=run_simulation(seed,20)
 local count50,sets50=run_simulation(seed,50)
 twenty_total=twenty_total+count20
 fifty_total=fifty_total+count50
 if count20==3 then twenty_complete=twenty_complete+1 end
 if count50==3 then fifty_complete=fifty_complete+1 end
 assert(count50>=count20,"additional 30 runs must not reduce completed sets")
 assert(sets20.pyre==false or sets20.pyre==true)
 assert(sets50.glacial==false or sets50.glacial==true)
end
local rate20=twenty_complete/120
local rate50=fifty_complete/120
local average20=twenty_total/120
local average50=fifty_total/120
assert(rate20>0.35 and rate20<0.95,"20-run set completion rate outside target economy")
assert(rate50>0.9,"50-run set completion rate should reward long-term play")
assert(average50>average20 and average50<=3)
print(string.format("OK: set economy 20 runs %.1f%% / %.2f sets, 50 runs %.1f%% / %.2f sets",rate20*100,average20,rate50*100,average50))
