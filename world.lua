-- world.lua
local Agent = require("agent")
local Evolution = require("evolution")
local PPO = require("ppo")
local utils = require("utils")

local World = {}
World.__index = World

function World.new(width, height, config)
    local self = setmetatable({}, World)
    self.width = width
    self.height = height
    self.config = config
    self.resources = {}
    self.hazards = {}
    self.agents = {}
    self.trainer = nil
    self.time = 0
    self.last_stat_time = 0
    self.stats = {generation=0, avg_energy=0, collected=0, avg_fitness=0}

    self:initObjects(config.resource_count, config.hazard_count)
    self:initPopulation(config.pop_size, config)
    
    if config.method == "evolution" then
        self.trainer = Evolution.new(self.agents, config)
    elseif config.method == "ppo" then
        self.trainer = PPO.new(self.agents, config)
    end
    return self
end

function World:initObjects(nres, nhaz)
    for i=1,nres do
        table.insert(self.resources, {
            x = math.random(10, self.width-10),
            y = math.random(10, self.height-10),
            r = self.config.resource_radius,
            gain = self.config.energy_gain
        })
    end
    for i=1,nhaz do
        table.insert(self.hazards, {
            x = math.random(10, self.width-10),
            y = math.random(10, self.height-10),
            r = self.config.hazard_radius,
            loss = self.config.energy_loss
        })
    end
end

function World:initPopulation(n, config)
    for i=1,n do
        local brain = require("neuralnetwork").new({3,4,2})
        local agent = Agent.new(
            math.random(self.r or 4, self.width - (self.r or 4)),
            math.random(self.r or 4, self.height - (self.r or 4)),
            brain,
            config
        )
        table.insert(self.agents, agent)
    end
end

function World:update(dt)
    self.time = self.time + dt

    -- двигаем агентов
    for _, agent in ipairs(self.agents) do
        agent:update(self, dt)
    end

    -- проверка столкновений
    self:checkCollisions()

    -- шаг тренера (эволюция / ppo)
    if self.trainer then
        self.trainer:step(self)
    end

    -- обновление статистики раз в секунду
    if self.time - self.last_stat_time >= 1 then
        self:updateStats()
        self.last_stat_time = self.time
    end
end

function World:checkCollisions()
    for _, agent in ipairs(self.agents) do
        -- ресурсы
        for _, res in ipairs(self.resources) do
            local d = utils.toroidalDist(agent.x, agent.y, res.x, res.y, self.width, self.height)
            if d < agent.r + res.r then
                agent.energy = agent.energy + res.gain
                self.stats.collected = self.stats.collected + 1
                res.x = math.random(10, self.width-10)
                res.y = math.random(10, self.height-10)
            end
        end
        -- угрозы
        for _, haz in ipairs(self.hazards) do
            local d = utils.toroidalDist(agent.x, agent.y, haz.x, haz.y, self.width, self.height)
            if d < agent.r + haz.r then
                agent.energy = agent.energy - haz.loss
                haz.x = math.random(10, self.width-10)
                haz.y = math.random(10, self.height-10)
            end
        end
    end
end

function World:updateStats()
    local sum = 0
    for _, a in ipairs(self.agents) do
        sum = sum + a.energy
    end
    self.stats.avg_energy = sum / #self.agents
    if self.config.method == "evolution" and self.trainer then
        self.stats.generation = self.trainer.generation or 0
    end
end

function World:draw(offsetX, offsetY)
    -- ресурсы (зелёные)
    love.graphics.setColor(0,1,0)
    for _, res in ipairs(self.resources) do
        love.graphics.circle("fill", offsetX + res.x, offsetY + res.y, res.r)
    end
    -- угрозы (красные)
    love.graphics.setColor(1,0,0)
    for _, haz in ipairs(self.hazards) do
        love.graphics.circle("fill", offsetX + haz.x, offsetY + haz.y, haz.r)
    end
    -- агенты (синие)
    love.graphics.setColor(0,0,1)
    for _, agent in ipairs(self.agents) do
        love.graphics.circle("fill", offsetX + agent.x, offsetY + agent.y, agent.r)
    end
    -- статистика
    love.graphics.setColor(1,1,1)
    local statsText = string.format("Gen: %d | Energy: %.1f | Coll: %d",
        self.stats.generation, self.stats.avg_energy, self.stats.collected)
    love.graphics.print(statsText, offsetX + 10, 10)
end

return World