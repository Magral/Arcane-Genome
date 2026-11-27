local genome = require "game.genome"
local keys = {"element", "form", "behavior", "effect", "trigger"}
local seen, count = {}, 0
for seed = 1, 1000 do
    local a, b = genome.generate(seed), genome.generate(seed)
    local parts = {}
    for _, key in ipairs(keys) do
        assert(type(a[key]) == "string" and a[key] == b[key])
        parts[#parts+1] = a[key]
    end
    local signature = table.concat(parts, ":")
    if not seen[signature] then seen[signature] = true; count = count + 1 end
end
assert(count > 100, "Недостаточное разнообразие")
print("OK: 1000 seeds; unique genomes:", count)
