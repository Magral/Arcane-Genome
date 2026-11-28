local screen=require "game.profile_screens"
local evolution=require "game.evolution"

for _,size in ipairs({{720,1280},{720,1440},{720,1600},{720,1760},{1080,2400}}) do
    local w,h=size[1],size[2]
    local layout=screen.layout(w,h)
    for key,rect in pairs(layout) do
        assert(rect.w>0 and rect.h>0,key)
        assert(rect.x-rect.w*0.5>=0 and rect.x+rect.w*0.5<=w,key..":width")
        assert(rect.y-rect.h*0.5>=0 and rect.y+rect.h*0.5<=h,key..":height")
    end
    for _,key in ipairs({"close","character_tab","inventory_tab","previous","next"}) do
        local r=layout[key]
        assert(screen.button_at(layout,r.x,r.y)==key,key)
    end
    local character=layout.character_tab
    local inventory=layout.inventory_tab
    assert(character.x+character.w*0.5<inventory.x-inventory.w*0.5,"tabs overlap")
end

local state=evolution.new()
evolution.add_materials(state,{cinder=7,frost=3,storm=2,prism=1})
state.genes.emberheart=2
state.genes.glacier=1
evolution.add_item(state,{id="ash_crown",name="Корона пепла",rarity="rare",level=2})
local run={progress={level=4,xp=3,next_xp=12,damage=1.2},player_hp=80,player_max_hp=100,element=1,
    mutation={name="Пламенный ген"},meta={research={power=2}},route={{},{},{}},route_index=2,route_room={name="Гнездо"},
}
local lines=screen.character_lines(run,state)
assert(table.concat(lines,"\n"):find("Здоровье: 80 / 100",1,true))
assert(table.concat(lines,"\n"):find("×1.16",1,true))
local page,number,total,count=screen.inventory_page(state,1,2)
assert(number==1 and total==2 and count==3)
assert(page[1]:find("Пепел: 7",1,true))
assert(page[3]:find("Сердце пламени",1,true))
local last,last_number=screen.inventory_page(state,99,2)
assert(last_number==2 and last[3]:find("Корона пепла",1,true))
print("Adaptive character and inventory screens passed")
