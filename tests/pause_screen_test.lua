local pause=require "game.pause_screen"

for _,size in ipairs({{720,1280},{720,1440},{720,1600},{720,1760},{1080,2400}}) do
    local width,height=size[1],size[2]
    local layout=pause.layout(width,height)
    for name,rect in pairs(layout) do
        assert(rect.w>0 and rect.h>0,name)
        assert(rect.x-rect.w*0.5>=0 and rect.x+rect.w*0.5<=width,name..":width")
        assert(rect.y-rect.h*0.5>=0 and rect.y+rect.h*0.5<=height,name..":height")
        assert(pause.hit(rect,rect.x,rect.y),name..":center")
        assert(pause.hit(rect,rect.x-rect.w*0.5+1,rect.y),name..":left")
        assert(pause.hit(rect,rect.x+rect.w*0.5-1,rect.y),name..":right")
    end
    assert(layout.toggle.h>=44 and layout.resume.h>=56)
    assert(layout.resume.y+layout.resume.h*0.5<layout.panel.y)
    assert(layout.resume.y-layout.resume.h*0.5>layout.panel.y-layout.panel.h*0.5)
end

local button=pause.layout(720,1280).toggle
assert(not pause.hit(button,button.x+button.w*0.5+1,button.y))
print("Adaptive pause screen layout and touch bounds passed")
