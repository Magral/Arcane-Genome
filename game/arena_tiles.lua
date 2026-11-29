-- Видимые изометрические тайлы пола без создания узлов за пределами экрана.
local M={}
local FLOOR_FRAMES={verdant="floor_verdant",ashen="floor_ashen",glacial="floor_glacial",storm="floor_storm"}
local FLOOR_TINTS={0.82,0.845,0.87,0.895,0.92,0.945,0.97,1.0}
function M.floor_frame(biome_id) return FLOOR_FRAMES[biome_id] or FLOOR_FRAMES.verdant end
function M.floor_tint(x,y)
    local ix,iy=math.floor(x),math.floor(y)
    local index=(ix*13+iy*7+ix*iy*3)%#FLOOR_TINTS
    return FLOOR_TINTS[index+1]
end
function M.floor_rotation(x,y)
    local ix,iy=math.floor(x),math.floor(y)
    return ((ix*7+iy*11+ix*iy*3)%2)*180
end
-- Зеркальные варианты плитки ломают повторяющийся рисунок, сохраняя швы ромба.
function M.floor_mirror(x,y)
    local ix,iy=math.floor(x),math.floor(y)
    return (ix*5+iy*3+ix*iy*7)%4
end
function M.visible(width,height,tile)
    local margin=tile*0.8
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
