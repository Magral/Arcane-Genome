local M={}
local upgrades={
{id="vitality",name="Живучесть",description="+20 к максимуму здоровья",hp=20},
{id="potency",name="Сила генома",description="+20% урона",damage=0.2},
{id="haste",name="Ускоренный каст",description="-12% перезарядки",cooldown=0.88},
{id="magnet",name="Генетический магнит",description="Больше материалов",loot=1},
{id="vigor",name="Регенерация",description="Восстановить 15 здоровья",heal=15}}
local function rng(seed) local s=math.floor(seed)%2147483647;if s<=0 then s=s+2147483646 end;return function() s=s*16807%2147483647;return s/2147483647 end end
function M.new(seed) return {level=1,xp=0,next_xp=10,materials=0,damage=1,cooldown=1,loot_bonus=0,seed=seed or 1,choices=nil} end
function M.add_xp(p,n) p.xp=p.xp+math.max(0,n or 0);local up=false;while p.xp>=p.next_xp do p.xp=p.xp-p.next_xp;p.level=p.level+1;p.next_xp=math.floor(p.next_xp*1.35+4);up=true end;return up end
function M.roll_choices(p) local random=rng(p.seed+p.level*7919);local pool={};for i=1,#upgrades do pool[i]=upgrades[i] end;local out={};for i=1,3 do local n=math.floor(random()*#pool)+1;out[#out+1]=pool[n];table.remove(pool,n) end;p.choices=out;return out end
function M.choose(p,i,player) local u=p.choices and p.choices[i];if not u then return false end;player.max_hp=(player.max_hp or 100)+(u.hp or 0);player.hp=math.min(player.max_hp,player.hp+(u.heal or 0));p.damage=p.damage*(1+(u.damage or 0));p.cooldown=p.cooldown*(u.cooldown or 1);p.loot_bonus=p.loot_bonus+(u.loot or 0);p.choices=nil;return true end
function M.add_materials(p,n) p.materials=p.materials+math.max(0,n or 0) end
return M
