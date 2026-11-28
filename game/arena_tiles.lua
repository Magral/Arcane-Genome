-- Видимые изометрические тайлы пола без создания узлов за пределами экрана.
local M={}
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
