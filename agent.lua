-- agent.lua
local utils = require("utils")

local Agent = {}
Agent.__index = Agent

function Agent.new(x, y, brain, config)
    local self = setmetatable({}, Agent)
    self.x = x
    self.y = y
    self.energy = config.start_energy
    self.last_energy = config.start_energy
    self.r = config.agent_radius
    self.brain = brain
    self.fitness = 0
    self.config = config
    self.stuck_counter = 0
    self.last_x = x
    self.last_y = y
    return self
end

function Agent:update(world, dt)
    -- сенсоры: ближайший объект с учётом тороидальности
    local nearest = self:getNearestToroidal(world)
    
    -- проверка на застревание
    local dx = self.x - self.last_x
    local dy = self.y - self.last_y
    local speed_mag = math.sqrt(dx*dx + dy*dy) / dt
    if speed_mag < 1 then
        self.stuck_counter = self.stuck_counter + 1
    else
        self.stuck_counter = 0
    end
    self.last_x = self.x
    self.last_y = self.y
    
    -- 5 входов: расстояние, тип, энергия, направление, застревание
    local inputs = {
        nearest.dist / 200,                    -- расстояние (0..1)
        nearest.type,                           -- тип объекта (-1,0,1)
        self.energy / self.config.start_energy, -- энергия (0..1)
        nearest.angle / math.pi,                 -- направление (-1..1)
        math.min(1, self.stuck_counter / 100)    -- застревание (0..1)
    }
    
    local outputs = self.brain:forward(inputs)
    
    -- действие с небольшим шумом
    local noise = (math.random()*2-1) * 0.2
    local angle = outputs[1] * 2 * math.pi + noise
    local speed = outputs[2] * 80 + noise * 20
    
    -- если застрял - резко меняем направление
    if self.stuck_counter > 50 then
        angle = angle + math.pi/2 + (math.random()*2-1) * math.pi/2
        self.stuck_counter = 40
    end

    -- движение
    self.x = self.x + math.cos(angle) * speed * dt
    self.y = self.y + math.sin(angle) * speed * dt
    
    -- тороидальные границы
    self.x = utils.wrap(self.x, 0, world.width)
    self.y = utils.wrap(self.y, 0, world.height)

    -- расход энергии
    self.energy = self.energy - 0.03 * math.abs(speed) * dt
    if self.energy < 0 then self.energy = 0 end
end

-- поиск ближайшего объекта с учётом тороидальности
function Agent:getNearestToroidal(world)
    local minDist = math.huge
    local nearestType = 0
    local nearestX, nearestY = 0, 0
    
    -- проверяем ресурсы
    for _, res in ipairs(world.resources) do
        local d = utils.toroidalDist(self.x, self.y, res.x, res.y, world.width, world.height)
        if d < minDist then
            minDist = d
            nearestType = 1
            nearestX, nearestY = res.x, res.y
        end
    end
    
    -- проверяем угрозы
    for _, haz in ipairs(world.hazards) do
        local d = utils.toroidalDist(self.x, self.y, haz.x, haz.y, world.width, world.height)
        if d < minDist then
            minDist = d
            nearestType = -1
            nearestX, nearestY = haz.x, haz.y
        end
    end
    
    -- вычисляем направление
    local angle = 0
    if nearestType ~= 0 then
        local dx, dy = utils.toroidalDelta(self.x, self.y, nearestX, nearestY, world.width, world.height)
        angle = math.atan2(dy, dx)
    end
    
    return {
        dist = minDist,
        type = nearestType,
        angle = angle
    }
end

function Agent:copy()
    local newAgent = Agent.new(self.x, self.y, self.brain:copy(), self.config)
    newAgent.energy = self.config.start_energy
    newAgent.last_energy = self.config.start_energy
    return newAgent
end

return Agent