local M={}
-- Координаты выбора в логическом пространстве GUI.
function M.column(x,w,n)
 return math.max(1,math.min(n,math.floor(x/w*n)+1))
end
function M.changed(cache,key,value)
 if cache[key]==value then return false end
 cache[key]=value
 return true
end
return M
