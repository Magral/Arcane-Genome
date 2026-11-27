-- Детерминированные мутации характеристик заклинания.
local M = {}
local mutations = {
    {id="ember_core", name="Жаркое ядро", element="fire", damage=1.35, cooldown=1.0, speed=1.0, radius=1.0},
    {id="blue_frost", name="Сверхохлаждение", element="ice", damage=1.25, cooldown=1.0, speed=1.0, radius=1.2},
    {id="storm_chain", name="Цепной разряд", element="lightning", damage=0.9, cooldown=0.85, speed=1.25, radius=1.0},
    {id="quick_cast", name="Быстрый каст", element="any", damage=0.9, cooldown=0.72, speed=1.0, radius=1.0},
    {id="heavy_focus", name="Тяжёлый фокус", element="any", damage=1.5, cooldown=1.18, speed=0.9, radius=1.0},
    {id="wide_sigil", name="Широкая печать", element="any", damage=1.0, cooldown=1.0, speed=1.0, radius=1.45}
}
local function rng(seed)
    local state = math.floor(seed) % 2147483647
    if state <= 0 then state = state + 2147483646 end
    return function()
        state = state * 16807 % 2147483647
        return state / 2147483647
    end
end
function M.roll(seed, element)
    local random = rng(seed)
    local selected = mutations[math.floor(random() * #mutations) + 1]
    local copy = {}
    for k,v in pairs(selected) do copy[k] = v end
    copy.applies = copy.element == "any" or copy.element == element
    return copy
end
function M.apply(base, mutation)
    return {
        damage = base.damage * (mutation.applies and mutation.damage or 1),
        cooldown = base.cooldown * (mutation.applies and mutation.cooldown or 1),
        speed = base.speed * (mutation.applies and mutation.speed or 1),
        radius = base.radius * (mutation.applies and mutation.radius or 1)
    }
end
return M
