-- config.lua
local function merge_config(base, specific)
    local result = {}
    for k, v in pairs(base) do
        result[k] = v
    end
    for k, v in pairs(specific) do
        result[k] = v
    end
    return result
end

local base_config = {
    agent_radius = 6,        -- немного увеличен
    resource_radius = 8,
    hazard_radius = 8,
    energy_gain = 10,
    energy_loss = 15,
    start_energy = 100,
    episode_length = 300      -- можно увеличить если нужно
}

return {
    -- Пара 1: стандартные условия (ЗЕЛЁНЫЕ) - УВЕЛИЧЕНО В 10 РАЗ
    evo_normal = merge_config(base_config, {
        method = "evolution",
        pop_size = 300,                    -- было 30 → стало 300
        elite_count = 30,                   -- было 3 → стало 30
        mutation_rate = 0.15,
        sigma = 0.1,
        resource_count = 150,                -- было 15 → стало 150
        hazard_count = 80,                   -- было 8 → стало 80
        color = {0, 1, 0},
        dynamic = false,
        border_text = "NORMAL"
    }),
    
    ppo_normal = merge_config(base_config, {
        method = "ppo",
        pop_size = 30,                       -- было 3 → стало 30
        learning_rate = 0.01,
        gamma = 0.99,
        epsilon = 0.2,
        epochs = 3,
        batch_size = 160,                    -- было 16 → стало 160
        resource_count = 150,                 -- было 15 → стало 150
        hazard_count = 80,                    -- было 8 → стало 80
        color = {0.3, 1, 0.3},
        dynamic = false,
        border_text = "NORMAL"
    }),
    
    -- Пара 2: дефицит ресурсов (ОРАНЖЕВЫЕ) - УВЕЛИЧЕНО В 10 РАЗ
    evo_low = merge_config(base_config, {
        method = "evolution",
        pop_size = 300,                       -- было 30 → стало 300
        elite_count = 30,                      -- было 3 → стало 30
        mutation_rate = 0.2,
        sigma = 0.15,
        resource_count = 30,                   -- было 3 → стало 30 (20% от 150)
        hazard_count = 80,                      -- было 8 → стало 80
        color = {1, 0.5, 0},
        dynamic = false,
        border_text = "LOW"
    }),
    
    ppo_low = merge_config(base_config, {
        method = "ppo",
        pop_size = 30,                         -- было 3 → стало 30
        learning_rate = 0.02,
        gamma = 0.99,
        epsilon = 0.2,
        epochs = 3,
        batch_size = 160,                      -- было 16 → стало 160
        resource_count = 30,                    -- было 3 → стало 30
        hazard_count = 80,                       -- было 8 → стало 80
        color = {1, 0.7, 0.2},
        dynamic = false,
        border_text = "LOW"
    }),
    
    -- Пара 3: динамический дефицит (КРАСНЫЕ) - УВЕЛИЧЕНО В 10 РАЗ
    evo_dynamic = merge_config(base_config, {
        method = "evolution",
        pop_size = 300,                        -- было 30 → стало 300
        elite_count = 30,                       -- было 3 → стало 30
        mutation_rate = 0.15,
        sigma = 0.1,
        resource_count = 150,                   -- было 15 → стало 150 (начальное)
        hazard_count = 80,                       -- было 8 → стало 80
        color = {1, 0, 0},
        dynamic = true,
        border_text = "DYNAMIC"
    }),
    
    ppo_dynamic = merge_config(base_config, {
        method = "ppo",
        pop_size = 30,                          -- было 3 → стало 30
        learning_rate = 0.01,
        gamma = 0.99,
        epsilon = 0.2,
        epochs = 3,
        batch_size = 160,                       -- было 16 → стало 160
        resource_count = 150,                    -- было 15 → стало 150
        hazard_count = 80,                        -- было 8 → стало 80
        color = {1, 0.3, 0.3},
        dynamic = true,
        border_text = "DYNAMIC"
    })
}