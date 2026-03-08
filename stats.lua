-- stats.lua
local Stats = {}
Stats.__index = Stats

function Stats.new(method)
    local self = setmetatable({}, Stats)
    self.method = method
    self.history = {
        time = {},
        generation = {},
        avg_energy = {},
        min_energy = {},
        max_energy = {},
        energy_variance = {},
        collected = {},
        collected_rate = {},
        survival_rate = {},
        collisions = {},
        exploration = {}
    }
    self.last_positions = {}  -- для расчёта исследования
    self.total_collected = 0
    self.total_collisions = 0
    return self
end

function Stats:update(world, agents)
    local time = world.time
    local n = #agents
    
    -- сбор энергии
    local energies = {}
    local alive = 0
    for i, agent in ipairs(agents) do
        energies[i] = agent.energy
        if agent.energy > 0 then alive = alive + 1 end
    end
    
    -- базовая статистика
    local sum = 0
    local max_e = -math.huge
    local min_e = math.huge
    for _, e in ipairs(energies) do
        sum = sum + e
        if e > max_e then max_e = e end
        if e < min_e then min_e = e end
    end
    local avg = sum / n
    
    -- дисперсия
    local variance = 0
    for _, e in ipairs(energies) do
        variance = variance + (e - avg)^2
    end
    variance = variance / n
    
    -- скорость сбора ресурсов
    local collected_rate = world.stats.collected - self.total_collected
    self.total_collected = world.stats.collected
    
    -- исследования (сколько новых клеток посетили)
    local explored = 0
    local grid_size = 20  -- размер клетки для дискретизации
    local w, h = world.width / grid_size, world.height / grid_size
    for _, agent in ipairs(agents) do
        local gx = math.floor(agent.x / grid_size)
        local gy = math.floor(agent.y / grid_size)
        local key = gx .. "," .. gy
        if not self.last_positions[key] then
            self.last_positions[key] = true
            explored = explored + 1
        end
    end
    
    -- запись в историю
    table.insert(self.history.time, time)
    table.insert(self.history.generation, world.stats.generation or 0)
    table.insert(self.history.avg_energy, avg)
    table.insert(self.history.min_energy, min_e)
    table.insert(self.history.max_energy, max_e)
    table.insert(self.history.energy_variance, variance)
    table.insert(self.history.collected, world.stats.collected)
    table.insert(self.history.collected_rate, collected_rate)
    table.insert(self.history.survival_rate, alive / n)
    table.insert(self.history.collisions, world.stats.collisions or 0)
    table.insert(self.history.exploration, explored)
end

function Stats:draw(offsetX, offsetY)
    local y = offsetY + 50
    local line_height = 15
    
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("=== " .. self.method:upper() .. " STATS ===", offsetX + 10, y)
    y = y + line_height
    
    if #self.history.time > 0 then
        local i = #self.history.time
        love.graphics.print(string.format("Time: %.1fs", self.history.time[i]), offsetX + 10, y)
        y = y + line_height
        love.graphics.print(string.format("Gen: %d", self.history.generation[i]), offsetX + 10, y)
        y = y + line_height
        love.graphics.print(string.format("Energy: avg %.1f", self.history.avg_energy[i]), offsetX + 10, y)
        y = y + line_height
        love.graphics.print(string.format("Min/Max: %.0f/%.0f", 
            self.history.min_energy[i], self.history.max_energy[i]), offsetX + 10, y)
        y = y + line_height
        love.graphics.print(string.format("Variance: %.1f", self.history.energy_variance[i]), offsetX + 10, y)
        y = y + line_height
        love.graphics.print(string.format("Collected: %d (%.1f/s)", 
            self.history.collected[i], self.history.collected_rate[i]), offsetX + 10, y)
        y = y + line_height
        love.graphics.print(string.format("Survival: %d%%", 
            self.history.survival_rate[i] * 100), offsetX + 10, y)
        y = y + line_height
        love.graphics.print(string.format("Explored: %d cells", 
            self.history.exploration[i]), offsetX + 10, y)
    end
end

function Stats:export(filename)
    local file = io.open(filename, "w")
    if not file then return end
    
    -- заголовки
    local headers = {}
    for key, _ in pairs(self.history) do
        table.insert(headers, key)
    end
    file:write(table.concat(headers, ",") .. "\n")
    
    -- данные
    for i = 1, #self.history.time do
        local row = {}
        for _, key in ipairs(headers) do
            table.insert(row, tostring(self.history[key][i]))
        end
        file:write(table.concat(row, ",") .. "\n")
    end
    
    file:close()
    print("Stats exported to " .. filename)
end

return Stats