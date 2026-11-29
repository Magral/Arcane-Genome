package.path="./?.lua;"..package.path
local tiles=require "game.arena_tiles"
local cases={{720,1280,520},{720,1600,620},{480,800,300}}
for _,case in ipairs(cases) do
    local cells=tiles.visible(case[1],case[2],100)
    assert(#cells<=case[3],"floor tile budget exceeded: "..#cells)
    local seen={}
    for _,cell in ipairs(cells) do
        local key=cell.x..":"..cell.y
        assert(not seen[key],"duplicate floor tile")
        seen[key]=true
        local sx=case[1]*0.5+(cell.x-cell.y)*50
        local sy=case[2]*0.5+(cell.x+cell.y)*25
        assert(sx>=-81 and sx<=case[1]+81 and sy>=-81 and sy<=case[2]+81,"tile outside visibility margin")
    end
end
assert(tiles.floor_frame("verdant")=="floor_verdant")
assert(tiles.floor_frame("ashen")=="floor_ashen")
assert(tiles.floor_frame("glacial")=="floor_glacial")
assert(tiles.floor_frame("storm")=="floor_storm")
assert(tiles.floor_frame("unknown")=="floor_verdant")
for y=-3,3 do
    for x=-3,3 do
        local tint=tiles.floor_tint(x,y)
        assert(tint>=0.88 and tint<=1.0,"floor tint outside safe range")
        assert(tint==tiles.floor_tint(x,y),"floor tint is not deterministic")
    end
end
print("Biomic floor atlas selection and tint tests passed")
print("arena tile budget tests passed")
