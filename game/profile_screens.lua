local evolution=require "game.evolution"
local M={}

function M.layout(width,height)
    local panel_width=math.min(width-32,640)
    local panel_height=math.min(height-48,760)
    local panel_x,panel_y=width*0.5,height*0.5
    local top=panel_y+panel_height*0.5
    local bottom=panel_y-panel_height*0.5
    return {
        shade={x=panel_x,y=panel_y,w=width,h=height},
        panel={x=panel_x,y=panel_y,w=panel_width,h=panel_height},
        content={x=panel_x,y=panel_y,w=panel_width-64,h=panel_height*0.52},
        title={x=panel_x,y=top-40,w=panel_width-96,h=36},
        character_tab={x=panel_x-panel_width*0.19,y=top-96,w=panel_width*0.32,h=52},
        inventory_tab={x=panel_x+panel_width*0.19,y=top-96,w=panel_width*0.32,h=52},
        close={x=panel_x+panel_width*0.5-44,y=top-40,w=80,h=48},
        previous={x=panel_x-panel_width*0.22,y=bottom+40,w=108,h=52},
        page={x=panel_x,y=bottom+40,w=140,h=32},
        next={x=panel_x+panel_width*0.22,y=bottom+40,w=108,h=52}
    }
end

function M.button_at(layout,x,y)
    for _,key in ipairs({"close","character_tab","inventory_tab","previous","next"}) do
        local rect=layout[key]
        if x>=rect.x-rect.w*0.5 and x<rect.x+rect.w*0.5
            and y>=rect.y-rect.h*0.5 and y<=rect.y+rect.h*0.5 then
            return key
        end
    end
end

function M.character_lines(run,state)
    local genes=evolution.gene_stats(state)
    local items=evolution.item_stats(state)
    local unique_genes,total_genes=0,0
    for _,count in pairs(state.genes or {}) do
        if count>0 then unique_genes=unique_genes+1;total_genes=total_genes+count end
    end
    local relic_count=#(state.items or {})
    local research=run.meta and run.meta.research or {}
    local synergy_count=#(state.synergies or {})
    local room_count=#(run.route or {})
    local element=({[1]="Огонь",[2]="Лёд",[3]="Молния"})[run.element] or "Не выбрана"
    local room=run.route_room and run.route_room.name or "Неизвестно"
    local lines={
        "Уровень: "..tostring(run.progress.level).."   Опыт: "..tostring(run.progress.xp).."/"..tostring(run.progress.next_xp),
        "Здоровье: "..tostring(run.player_hp).." / "..tostring(run.player_max_hp),
        "Стихия: "..element.."   Мутация: "..tostring(run.mutation and run.mutation.name or "нет"),
        "Развитие урона: ×"..string.format("%.2f",run.progress.damage*(1+(research.power or 0)*0.04)),
        "Гены: ×"..string.format("%.2f",genes.damage).." урона   ×"..string.format("%.2f",genes.rate).." темпа",
        "Реликвии: ×"..string.format("%.2f",items.damage).." урона   ×"..string.format("%.2f",items.rate).." темпа",
        "Защита: "..math.floor((items.ward or 0)*100).."%   Удача: +"..string.format("%.2f",items.fortune or 0),
        "Гены: "..unique_genes.." видов / "..total_genes.." копий   Реликвии: "..relic_count,
        "Синергии: "..synergy_count.."   Комната: "..tostring(run.route_index).."/"..tostring(room_count).." — "..room
    }
    return lines
end

local function inventory_entries(state)
    local entries={}
    local genes={}
    for id,count in pairs(state.genes or {}) do
        if count>0 then
            local info=evolution.gene_info(id)
            genes[#genes+1]={name=info and info.name or id,count=count,generation=evolution.gene_generation(id) or 0}
        end
    end
    table.sort(genes,function(a,b) return a.name<b.name end)
    for _,gene in ipairs(genes) do
        entries[#entries+1]="Ген · "..gene.name.." ×"..gene.count.." · G"..gene.generation
    end
    local rarity_names={common="обычная",uncommon="необычная",rare="редкая",epic="эпическая",legendary="легендарная"}
    for _,item in ipairs(state.items or {}) do
        entries[#entries+1]="Реликвия · "..tostring(item.name or item.id).." · "..tostring(rarity_names[item.rarity] or item.rarity or "редкая").." · ур. "..tostring(item.level or 1)
    end
    return entries
end

function M.inventory_page(state,page,page_size)
    page_size=math.max(1,math.floor(page_size or 5))
    local entries=inventory_entries(state)
    local pages=math.max(1,math.ceil(#entries/page_size))
    page=math.max(1,math.min(pages,math.floor(page or 1)))
    local lines={
        "Пепел: "..tostring(state.materials.cinder or 0).."   Иней: "..tostring(state.materials.frost or 0),
        "Штормовые осколки: "..tostring(state.materials.storm or 0).."   Призмы: "..tostring(state.materials.prism or 0)
    }
    if #entries==0 then
        lines[#lines+1]="Инвентарь пока пуст"
    else
        local first=(page-1)*page_size+1
        for i=first,math.min(#entries,first+page_size-1) do lines[#lines+1]=entries[i] end
    end
    return lines,page,pages,#entries
end

return M
