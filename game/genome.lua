local M = {}
local genes = {
    {"fire", "ice", "lightning", "chaos", "shadow"},
    {"orb", "beam", "orbit", "wave", "spiral"},
    {"homing", "piercing", "split"},
    {"burn", "freeze", "burst", "drain"},
    {"hit", "critical", "kill"}
}
local keys = {"element", "form", "behavior", "effect", "trigger"}
function M.generate(seed)
    local state = math.floor(seed) % 2147483647
    if state == 0 then state = 1 end
    local spell = {}
    for i, pool in ipairs(genes) do
        state = state * 16807 % 2147483647
        spell[keys[i]] = pool[state % #pool + 1]
    end
    return spell
end
return M
