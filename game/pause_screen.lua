local M={}

function M.layout(width,height)
    local panel_width=math.min(width-32,520)
    local panel_height=math.min(height-48,320)
    local panel_x,panel_y=width*0.5,height*0.5
    return {
        toggle={x=width-56,y=height-24,w=96,h=44},
        panel={x=panel_x,y=panel_y,w=panel_width,h=panel_height},
        title={x=panel_x,y=panel_y+panel_height*0.24,w=panel_width-32,h=36},
        hint={x=panel_x,y=panel_y+panel_height*0.04,w=panel_width-32,h=32},
        resume={x=panel_x,y=panel_y-panel_height*0.22,w=math.min(panel_width-40,360),h=64}
    }
end

function M.hit(rect,x,y)
    return x>=rect.x-rect.w*0.5 and x<rect.x+rect.w*0.5
        and y>=rect.y-rect.h*0.5 and y<=rect.y+rect.h*0.5
end

return M
