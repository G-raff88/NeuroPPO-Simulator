-- config.lua
return {
    evolution = {
        method = "evolution",
        pop_size = 50,
        elite_count = 5,
        mutation_rate = 0.15,
        sigma = 0.1,
        resource_count = 20,
        hazard_count = 10,
        agent_radius = 4,
        resource_radius = 6,
        hazard_radius = 6,
        energy_gain = 10,
        energy_loss = 15,
        start_energy = 100,
        episode_length = 300
    },
    ppo = {
        method = "ppo",
        pop_size = 5,                   -- теперь 5 агентов
        learning_rate = 0.01,
        gamma = 0.99,
        epsilon = 0.2,
        epochs = 5,
        batch_size = 32,
        resource_count = 20,
        hazard_count = 10,
        agent_radius = 4,
        resource_radius = 6,
        hazard_radius = 6,
        energy_gain = 10,
        energy_loss = 15,
        start_energy = 100,
        episode_length = 300
    }
}