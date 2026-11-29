-- Видимые изометрические тайлы пола без создания узлов за пределами экрана.
local M={}
local FLOOR_FRAMES={verdant="floor_verdant",ashen="floor_ashen",glacial="floor_glacial",storm="floor_storm"}
local FLOOR_TINTS={0.88,0.92,0.96,1.0}
function M.floor_frame(biome_id) return FLOOR_FRAMES[biome_id] or FLOOR_FRAMES.verdant end
function M.floor_tint(x,y)
    local index=(math.floor(x)*13+math.floor(y)*7)%#FLOOR_TINTS
    return FLOOR_TINTS[index+1]
end
function M.visible(width,height,tile)
    local margin=tile*0.7072
    local span=math.ceil(0.5*((width*0.5+margin)/(tile*0.5)+(height*0.5+margin)/(tile*0.25)))
    local out={}
    for y=-span,span do
        for x=-span,span do
            local sx=width*0.5+(x-y)*tile*0.5
            local sy=height*0.5+(x+y)*tile*0.25
            if sx>=-margin and sx<=width+margin and sy>=-margin and sy<=height+margin then
                out[#out+1]={x=x,y=y}
            end
        end
    end
    return out
end
return M
