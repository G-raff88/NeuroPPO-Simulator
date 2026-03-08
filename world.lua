-- world.lua
local Agent = require("agent")
local Evolution = require("evolution")
local PPO = require("ppo")
local utils = require("utils")
local Stats = require("stats")
local StatsWriter = require("stats_writer")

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
    self.stats = {
        generation = 0,
        avg_energy = 0,
        collected = 0,
        collisions = 0,
        current_resources = config.resource_count
    }
    self.visited = {}
    self.initial_resources = config.resource_count
    self.dynamic_phase = 0
    
    self.stats_collector = Stats.new(config.method or "unknown")
    self.stats_writer = StatsWriter.new(world_counter, config)
    world_counter = (world_counter or 0) + 1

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
        -- 5 входов: расстояние, тип, энергия, направление, застревание
        local brain = require("neuralnetwork").new({5, 4, 2})
        local agent = Agent.new(
            math.random(self.config.agent_radius, self.width - self.config.agent_radius),
            math.random(self.config.agent_radius, self.height - self.config.agent_radius),
            brain,
            config
        )
        table.insert(self.agents, agent)
    end
end

function World:update(dt)
    self.time = self.time + dt

    -- динамическое изменение ресурсов
    if self.config.dynamic then
        self:updateDynamicResources()
    end

    -- двигаем агентов
    for _, agent in ipairs(self.agents) do
        agent:update(self, dt)
    end

    -- проверка столкновений
    self:checkCollisions()

    -- шаг тренера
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
                self.stats.collisions = self.stats.collisions + 1
                haz.x = math.random(10, self.width-10)
                haz.y = math.random(10, self.height-10)
            end
        end
    end
end

function World:updateDynamicResources()
    if self.time < 150 then
        self.dynamic_phase = 0
        return
    end
    
    if self.time < 300 then
        self.dynamic_phase = 1
        local progress = (self.time - 30) / 30
        local target = math.max(4, math.floor(self.initial_resources * (1 - progress * 0.8)))
        self:setResourceCount(target)
    else
        self.dynamic_phase = 2
        self:setResourceCount(4)
    end
    
    self.stats.current_resources = #self.resources
end

function World:setResourceCount(target_count)
    local current = #self.resources
    
    if current < target_count then
        for i = current + 1, target_count do
            table.insert(self.resources, {
                x = math.random(10, self.width-10),
                y = math.random(10, self.height-10),
                r = self.config.resource_radius,
                gain = self.config.energy_gain
            })
        end
    elseif current > target_count then
        for i = current, target_count + 1, -1 do
            table.remove(self.resources, i)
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
    
    self.stats_collector:update(self, self.agents)
    
    -- записываем в CSV
    if self.stats_writer then
        self.stats_writer:add_record(self, self.stats_collector.history, self.agents)
    end
end

function World:draw(offsetX, offsetY)
    local border_color = self.config.color or {1, 1, 1}
    
    -- ресурсы (зелёные)
    love.graphics.setColor(0, 1, 0)
    for _, res in ipairs(self.resources) do
        love.graphics.circle("fill", offsetX + res.x, offsetY + res.y, res.r)
    end
    
    -- угрозы (красные)
    love.graphics.setColor(1, 0, 0)
    for _, haz in ipairs(self.hazards) do
        love.graphics.circle("fill", offsetX + haz.x, offsetY + haz.y, haz.r)
    end
    
    -- агенты (синие)
    love.graphics.setColor(0, 0, 1)
    for _, agent in ipairs(self.agents) do
        love.graphics.circle("fill", offsetX + agent.x, offsetY + agent.y, agent.r)
    end
    
    -- фон для текста статистики
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", offsetX + 10, offsetY + 10, 280, 90)
    
    -- статистика
    love.graphics.setColor(border_color)
    love.graphics.setFont(love.graphics.newFont(14))
    
    local phase_text = ""
    if self.config.dynamic then
        if self.dynamic_phase == 0 then phase_text = " NORM"
        elseif self.dynamic_phase == 1 then phase_text = " RED"
        else phase_text = " LOW"
        end
    end
    
    local method_text = self.config.method:upper()
    if self.config.method == "evolution" then
        method_text = "EVOLUTION"
    else
        method_text = "PPO"
    end
    
    local line1 = string.format("%s%s | Res:%d", 
        method_text, phase_text, self.stats.current_resources)
    local line2 = string.format("Gen:%d | Energy:%.1f", 
        self.stats.generation, self.stats.avg_energy)
    local line3 = string.format("Collected:%d | Collisions:%d", 
        self.stats.collected, self.stats.collisions)
    
    love.graphics.print(line1, offsetX + 15, offsetY + 15)
    love.graphics.print(line2, offsetX + 15, offsetY + 35)
    love.graphics.print(line3, offsetX + 15, offsetY + 55)
    
    -- подробная статистика
    self.stats_collector:draw(offsetX, offsetY)
    
    -- рамка мира
    love.graphics.setColor(border_color)
    love.graphics.setLineWidth(6)
    love.graphics.rectangle("line", offsetX + 3, offsetY + 3, self.width - 6, self.height - 6)
    
    -- текст условия внизу
    love.graphics.setColor(border_color)
    love.graphics.setFont(love.graphics.newFont(18))
    local condition_text = self.config.border_text or ""
    local text_width = love.graphics.getFont():getWidth(condition_text)
    love.graphics.print(condition_text, 
        offsetX + (self.width - text_width) / 2, 
        offsetY + self.height - 25)
end

function World:destroy()
    if self.stats_writer then
        self.stats_writer:flush()
    end
end

return World