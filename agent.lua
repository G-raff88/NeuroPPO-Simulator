-- agent.lua
local utils = require("utils")

local Agent = {}
Agent.__index = Agent

function Agent.new(x, y, brain, config)
    local self = setmetatable({}, Agent)
    self.x = x
    self.y = y
    self.energy = config.start_energy
    self.r = config.agent_radius
    self.brain = brain
    self.fitness = 0
    self.config = config
    return self
end

function Agent:update(world, dt)
    -- сенсоры: ближайший объект с учётом тороидальности
    local nearest = self:getNearestToroidal(world)
    local inputs = {
        nearest.dist / 200,           -- нормированное тороидальное расстояние
        nearest.type,                  -- 1 ресурс, -1 угроза, 0 если нет
        self.energy / self.config.start_energy
    }
    
    local outputs = self.brain:forward(inputs)
    local angle = outputs[1] * 2 * math.pi   -- [-1..1] -> [0..2pi]
    local speed = outputs[2] * 100           -- [-1..1] -> [-100..100]

    -- движение
    self.x = self.x + math.cos(angle) * speed * dt
    self.y = self.y + math.sin(angle) * speed * dt
    
    -- тороидальные границы (появление с другой стороны)
    self.x = utils.wrap(self.x, 0, world.width)
    self.y = utils.wrap(self.y, 0, world.height)

    -- расход энергии за движение
    self.energy = self.energy - 0.05 * math.abs(speed) * dt
    if self.energy < 0 then self.energy = 0 end
end

-- поиск ближайшего объекта с учётом тороидальности мира
function Agent:getNearestToroidal(world)
    local minDist = math.huge
    local nearestType = 0
    
    -- проверяем ресурсы
    for _, res in ipairs(world.resources) do
        local d = utils.toroidalDist(self.x, self.y, res.x, res.y, world.width, world.height)
        if d < minDist then
            minDist = d
            nearestType = 1
        end
    end
    
    -- проверяем угрозы
    for _, haz in ipairs(world.hazards) do
        local d = utils.toroidalDist(self.x, self.y, haz.x, haz.y, world.width, world.height)
        if d < minDist then
            minDist = d
            nearestType = -1
        end
    end
    
    return {dist = minDist, type = nearestType}
end

function Agent:copy()
    local newAgent = Agent.new(self.x, self.y, self.brain:copy(), self.config)
    newAgent.energy = self.config.start_energy
    return newAgent
end

return Agent