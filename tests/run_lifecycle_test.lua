local lifecycle = require "game.run_lifecycle"

local deleted, enabled = {}, {}
local gui = {
    delete_node = function(node) deleted[#deleted+1] = node end,
    set_enabled = function(node, value) enabled[node] = value end,
    pick_node = function(node, x, y) return node == "restart" and x >= 10 and y >= 20 end,
}
local state = {
    projectiles={{node="projectile",halo="halo"}},
    particles={{node="particle"}},
    pickups={{node="drop",core="drop_core"}},
    enemies={{
        node="enemy",hp_bg="hp_bg",hp_bar="hp_bar",telegraph_node="warning",
        telegraph_node_b="warning_b",label="label",visual_aura="aura",
        visual_pixels={{node="pixel"}},visual_orbits={{node="orbit"}},telegraph={kind="circle"},
    }},
    moving=true,boss_alive=true,
}
lifecycle.clear_visuals(state,gui)
assert(table.concat(deleted,",")=="projectile,halo,particle,drop,drop_core")
assert(#state.projectiles==0 and #state.particles==0 and #state.pickups==0)
assert(state.moving==false and state.boss_alive==false)
assert(state.enemies[1].telegraph==nil)
for _,key in ipairs({"enemy","hp_bg","hp_bar","warning","warning_b","label","aura","pixel","orbit"}) do
    assert(enabled[key]==false,key)
end

local reboots=0
local defeat={run_saved=true,restart_button="restart"}
local function reboot() reboots=reboots+1 end
assert(not lifecycle.handle_defeat_touch(defeat,"other",{pressed=true,x=10,y=20},"touch",gui,reboot))
assert(lifecycle.handle_defeat_touch(defeat,"touch",{pressed=true,x=9,y=20},"touch",gui,reboot))
assert(reboots==0)
assert(lifecycle.handle_defeat_touch(defeat,"touch",{pressed=true,x=10,y=20},"touch",gui,reboot))
assert(reboots==1)
assert(lifecycle.handle_defeat_touch(defeat,"touch",{pressed=false,x=10,y=20},"touch",gui,reboot))
assert(reboots==1)
assert(not lifecycle.handle_defeat_touch({run_saved=false},"touch",{pressed=true,x=10,y=20},"touch",gui,reboot))
print("Run lifecycle cleanup and defeat touch regression passed")
