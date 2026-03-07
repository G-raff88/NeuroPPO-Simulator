-- evolution.lua
local Evolution = {}
Evolution.__index = Evolution

function Evolution.new(agents, config)
    local self = setmetatable({}, Evolution)
    self.agents = agents
    self.config = config
    self.pop_size = config.pop_size
    self.elite_count = config.elite_count
    self.mutation_rate = config.mutation_rate
    self.sigma = config.sigma or 0.1
    self.generation = 0
    self.episode_length = config.episode_length or 300
    self.step_counter = 0
    return self
end

function Evolution:step(world)
    self.step_counter = self.step_counter + 1
    if self.step_counter < self.episode_length then
        return
    end
    self.step_counter = 0

    -- сбор фитнеса (накопленная энергия)
    for _, agent in ipairs(self.agents) do
        agent.fitness = agent.energy
    end

    -- сортировка по убыванию фитнеса
    table.sort(self.agents, function(a,b) return a.fitness > b.fitness end)

    -- элита
    local elites = {}
    for i=1, self.elite_count do
        table.insert(elites, self.agents[i]:copy())
    end

    -- новое поколение
    local new_agents = {}
    for i=1, self.pop_size do
        if i <= self.elite_count then
            new_agents[i] = elites[i]
        else
            local parent = elites[math.random(1, self.elite_count)]
            local child = parent:copy()
            child.brain:mutate(self.mutation_rate, self.sigma)
            new_agents[i] = child
        end
    end

    self.agents = new_agents
    self.generation = self.generation + 1

    -- сброс позиций и энергии для нового эпизода
    for _, agent in ipairs(self.agents) do
        agent.x = math.random(10, world.width-10)
        agent.y = math.random(10, world.height-10)
        agent.energy = self.config.start_energy
    end
end

return Evolution