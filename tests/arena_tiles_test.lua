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
        assert(sx>=-71 and sx<=case[1]+71 and sy>=-71 and sy<=case[2]+71,"tile outside visibility margin")
    end
end
print("arena tile budget tests passed")
