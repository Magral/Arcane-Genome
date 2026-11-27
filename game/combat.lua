-- Простая модель врагов: преследование, дистанция контакта и здоровье.
local M = {}
function M.spawn(x, y, hp, speed, kind)
    return {x=x,y=y,hp=hp,max_hp=hp,speed=speed,kind=kind or "wisp",attack_cooldown=0,alive=true}
end
function M.update_enemy(enemy, player_x, player_y, dt)
    if not enemy.alive then return 0 end
    local dx,dy=player_x-enemy.x,player_y-enemy.y
    local dist=math.sqrt(dx*dx+dy*dy)
    if dist>0.001 then
        local step=math.min(dist,enemy.speed*dt)
        enemy.x=enemy.x+dx/dist*step
        enemy.y=enemy.y+dy/dist*step
    end
    enemy.attack_cooldown=math.max(0,enemy.attack_cooldown-dt)
    if dist<30 and enemy.attack_cooldown<=0 then
        enemy.attack_cooldown=0.9
        return 1
    end
    return 0
end
function M.damage(enemy, amount)
    if not enemy.alive then return false end
    enemy.hp=math.max(0,enemy.hp-amount)
    if enemy.hp==0 then enemy.alive=false; return true end
    return false
end
return M
