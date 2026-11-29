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
local tint_values={}
local mirror_values={}
for y=-8,8 do
    for x=-8,8 do
        local tint=tiles.floor_tint(x,y)
        assert(tint>=0.82 and tint<=1.0,"floor tint outside safe range")
        assert(tint==tiles.floor_tint(x,y),"floor tint is not deterministic")
        tint_values[tint]=true
        local rotation=tiles.floor_rotation(x,y)
        assert(rotation==0 or rotation==180,"floor rotation is invalid")
        assert(rotation==tiles.floor_rotation(x,y),"floor rotation is not deterministic")
        local mirror=tiles.floor_mirror(x,y)
        assert(mirror>=0 and mirror<=3 and mirror%1==0,"floor mirror is invalid")
        assert(mirror==tiles.floor_mirror(x,y),"floor mirror is not deterministic")
        mirror_values[mirror]=true
    end
end
local unique=0;for _ in pairs(tint_values) do unique=unique+1 end
assert(unique>=6,"floor tint variation is too subtle")
local mirror_unique=0;for _ in pairs(mirror_values) do mirror_unique=mirror_unique+1 end
assert(mirror_unique==4,"all mirrored floor tile orientations must be used")
print("Biomic floor atlas selection and tint tests passed")
print("arena tile budget tests passed")
