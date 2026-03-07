-- ppo.lua
local PPO = {}
PPO.__index = PPO

function PPO.new(agents, config)
    local self = setmetatable({}, PPO)
    self.agents = agents
    self.config = config
    self.step_counter = 0
    self.episode_length = config.episode_length or 300
    return self
end

function PPO:step(world)
    self.step_counter = self.step_counter + 1
    if self.step_counter < self.episode_length then
        return
    end
    self.step_counter = 0

    -- простейшее "обновление" — каждый агент получает шанс на мутацию, если плох
    for _, agent in ipairs(self.agents) do
        if agent.energy < 20 then
            agent.brain:mutate(0.3, 0.05)
            agent.energy = self.config.start_energy
            agent.x = math.random(10, world.width-10)
            agent.y = math.random(10, world.height-10)
        end
    end
end

return PPO