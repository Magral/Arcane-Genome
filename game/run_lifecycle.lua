local M = {}

function M.clear_visuals(state, gui_api)
    for _,projectile in ipairs(state.projectiles or {}) do
        if projectile.node then gui_api.delete_node(projectile.node) end
        if projectile.halo then gui_api.delete_node(projectile.halo) end
    end
    state.projectiles = {}

    for _,particle in ipairs(state.particles or {}) do
        if particle.node then gui_api.delete_node(particle.node) end
    end
    state.particles = {}

    for _,pickup in ipairs(state.pickups or {}) do
        if pickup.node then gui_api.delete_node(pickup.node) end
        if pickup.core then gui_api.delete_node(pickup.core) end
    end
    state.pickups = {}

    for _,enemy in ipairs(state.enemies or {}) do
        for _,key in ipairs({"node", "hp_bg", "hp_bar", "telegraph_node", "telegraph_node_b", "label", "visual_aura"}) do
            local node = enemy[key]
            if node then gui_api.set_enabled(node, false) end
        end
        for _,part in ipairs(enemy.visual_pixels or {}) do
            if part.node then gui_api.set_enabled(part.node, false) end
        end
        for _,part in ipairs(enemy.visual_orbits or {}) do
            if part.node then gui_api.set_enabled(part.node, false) end
        end
        enemy.telegraph = nil
    end

    state.moving = false
    state.boss_alive = false
end

function M.handle_defeat_touch(state, action_id, action, touch_id, gui_api, reboot)
    if not state.run_saved or action_id ~= touch_id then
        return false
    end
    if action and action.pressed and state.restart_button
        and gui_api.pick_node(state.restart_button, action.x, action.y) then
        reboot()
    end
    -- Любое касание на экране поражения поглощается, чтобы не менять цель игрока.
    return true
end

return M
