-- Адаптивная раскладка и безопасный перенос текста экранов выбора.
local M={}
function M.layout(width,height)
 width=math.max(1,tonumber(width) or 1);height=math.max(1,tonumber(height) or 1)
 local gap=12
 local card_width=math.min(280,(width-32-gap*2)/3)
 local card_height=math.min(270,height*0.27)
 local y=height*0.44
 local cards={}
 for i=1,3 do cards[i]={x=width*(i-0.5)/3,y=y,w=card_width,h=card_height} end
 return {cards=cards,title={x=width*0.5,y=math.min(height-30,y+card_height*0.5+34)}}
end
local function codepoints(s)
 local out={}
 for i=1,#s do
  local b=s:byte(i)
  if b<128 or b>=192 then
   local width=b<128 and 1 or (b<224 and 2 or (b<240 and 3 or 4))
   out[#out+1]=s:sub(i,math.min(#s,i+width-1))
  end
 end
 return out
end
function M.wrap(text,max_chars,max_lines)
 max_chars=math.max(1,math.floor(max_chars or 20));max_lines=math.max(1,math.floor(max_lines or 8))
 local lines={}
 for paragraph in tostring(text or ""):gmatch("[^\n]+") do
  local line=""
  for word in paragraph:gmatch("%S+") do
   local count=#codepoints(word)
   local current=#codepoints(line)
   if current>0 and current+1+count>max_chars then lines[#lines+1]=line;line="" end
   if count>max_chars then
    local chars=codepoints(word)
    while #chars>0 and #lines<max_lines do
     if line~="" then lines[#lines+1]=line;line="" end
     local chunk={}
     for i=1,math.min(max_chars,#chars) do chunk[#chunk+1]=table.remove(chars,1) end
     if #chars>0 then lines[#lines+1]=table.concat(chunk) else line=table.concat(chunk) end
    end
   else line=line=="" and word or (line.." "..word) end
   if #lines>=max_lines then break end
  end
  if #lines>=max_lines then break end
  if line~="" then lines[#lines+1]=line end
  if #lines>=max_lines then break end
 end
 while #lines>max_lines do table.remove(lines) end
 if #lines==max_lines then
  local chars=codepoints(lines[max_lines])
  if #chars>=max_chars then chars[max_chars]="…";lines[max_lines]=table.concat(chars) end
 end
 return table.concat(lines,"\n")
end
function M.card_at(layout,x,y,count)
 for i=1,math.min(count or 3,#(layout and layout.cards or {})) do
  local r=layout.cards[i]
  if x>=r.x-r.w*0.5 and x<=r.x+r.w*0.5 and y>=r.y-r.h*0.5 and y<=r.y+r.h*0.5 then return i end
 end
end
return M
