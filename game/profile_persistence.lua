-- Транзакционная запись runtime-прогресса: подтверждаем изменения только после sys.save.
local M={}
local save=require "game.save"
local function safe_nonnegative(value,fallback)
 local n=tonumber(value)
 if not n or n~=n or n==math.huge or n==-math.huge then return fallback end
 return math.max(0,math.floor(n))
end
function M.commit(profile,evolution,quests,contracts,pending_kills,best_level,storage)
 if type(profile)~="table" then return false,"invalid_profile" end
 local snapshot=save.copy(profile)
 snapshot.meta=type(snapshot.meta)=="table" and snapshot.meta or save.defaults().meta
 snapshot.evolution=save.copy(evolution or profile.evolution or {})
 snapshot.quests=save.copy(quests or profile.quests or {})
 snapshot.contracts=save.copy(contracts or profile.contracts or {})
 snapshot.meta.total_kills=safe_nonnegative(snapshot.meta.total_kills,0)+safe_nonnegative(pending_kills,0)
 snapshot.meta.best_level=math.max(safe_nonnegative(snapshot.meta.best_level,1),safe_nonnegative(best_level,1))
 local ok,err=save.store(snapshot,storage)
 if not ok then return false,err or "save_failed" end
 profile.evolution=snapshot.evolution
 profile.quests=snapshot.quests
 profile.contracts=snapshot.contracts
 profile.meta=type(profile.meta)=="table" and profile.meta or {}
 profile.meta.total_kills=snapshot.meta.total_kills
 profile.meta.best_level=snapshot.meta.best_level
 return true
end
return M
