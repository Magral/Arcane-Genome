local M={}
function M.drop(seed,kind,bonus) local s=math.floor(seed)%2147483647;if s<=0 then s=s+2147483646 end;s=s*16807%2147483647;local r=s/2147483647;local xp=kind=="elite" and 8 or kind=="stalker" and 5 or 3;local material=r<(0.18+(bonus or 0)*0.08) and (kind=="elite" and 3 or 1) or 0;return {xp=xp,materials=material,rare=material>0 and r<0.08} end
return M
