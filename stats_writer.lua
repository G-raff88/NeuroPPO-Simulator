-- stats_writer.lua
local StatsWriter = {}
StatsWriter.__index = StatsWriter

function StatsWriter.new(world_id, config)
    local self = setmetatable({}, StatsWriter)
    self.world_id = world_id
    self.method = config.method
    self.config = config
    self.filename = string.format("stats_%02d_%s.csv", world_id, config.method)
    
    -- заголовки для CSV
    self.headers = {
        "timestamp",
        "time",
        "generation",
        "method",
        "condition",
        "dynamic_phase",
        "resources_count",
        "hazards_count",
        "population",
        "avg_energy",
        "min_energy",
        "max_energy",
        "energy_variance",
        "total_collected",
        "collected_rate",
        "total_collisions",
        "collisions_rate",
        "survival_rate",
        "exploration_cells",
        "best_fitness",
        "avg_fitness"
    }
    
    -- буфер для пакетной записи
    self.buffer = {}
    self.buffer_size = 0
    self.max_buffer = 100  -- записывать каждые 100 записей
    
    -- открываем файл и пишем заголовки
    self:init_file()
    
    return self
end

function StatsWriter:init_file()
    local file, err = io.open(self.filename, "w")
    if file then
        file:write(table.concat(self.headers, ",") .. "\n")
        file:close()
    else
        print("Error creating file " .. self.filename .. ": " .. (err or "unknown"))
    end
end

function StatsWriter:write_batch()
    if self.buffer_size == 0 then return end
    
    local file, err = io.open(self.filename, "a")
    if not file then
        print("Error opening file " .. self.filename)
        return
    end
    
    for i = 1, self.buffer_size do
        local row = self.buffer[i]
        local line = {}
        for _, header in ipairs(self.headers) do
            local value = row[header]
            if value == nil then value = "" end
            -- форматирование чисел
            if type(value) == "number" then
                if value % 1 == 0 then
                    value = string.format("%d", value)
                else
                    value = string.format("%.4f", value)
                end
            end
            table.insert(line, tostring(value))
        end
        file:write(table.concat(line, ",") .. "\n")
    end
    
    file:close()
    self.buffer = {}
    self.buffer_size = 0
end

function StatsWriter:add_record(world, stats_history, agents)
    local i = #stats_history.time
    if i == 0 then return end
    
    -- вычисляем дополнительные метрики
    local collected_rate = stats_history.collected_rate[i] or 0
    local collisions_rate = 0
    if i > 1 and stats_history.time[i] > stats_history.time[i-1] then
        local dt = stats_history.time[i] - stats_history.time[i-1]
        collisions_rate = (stats_history.collisions[i] - stats_history.collisions[i-1]) / dt
    end
    
    -- фитнес (для эволюции)
    local best_fitness = 0
    local avg_fitness = 0
    if agents and #agents > 0 then
        local sum = 0
        for _, agent in ipairs(agents) do
            sum = sum + (agent.fitness or agent.energy)
            if agent.fitness > best_fitness then best_fitness = agent.fitness end
        end
        avg_fitness = sum / #agents
    end
    
    local record = {
        timestamp = os.time(),
        time = stats_history.time[i],
        generation = stats_history.generation[i] or 0,
        method = self.method,
        condition = self.config.border_text or "unknown",
        dynamic_phase = world.dynamic_phase or 0,
        resources_count = world.stats.current_resources or #world.resources,
        hazards_count = #world.hazards,
        population = #agents,
        avg_energy = stats_history.avg_energy[i] or 0,
        min_energy = stats_history.min_energy[i] or 0,
        max_energy = stats_history.max_energy[i] or 0,
        energy_variance = stats_history.energy_variance[i] or 0,
        total_collected = stats_history.collected[i] or 0,
        collected_rate = collected_rate,
        total_collisions = stats_history.collisions[i] or 0,
        collisions_rate = collisions_rate,
        survival_rate = stats_history.survival_rate[i] or 0,
        exploration_cells = stats_history.exploration[i] or 0,
        best_fitness = best_fitness,
        avg_fitness = avg_fitness
    }
    
    -- добавляем в буфер
    self.buffer_size = self.buffer_size + 1
    self.buffer[self.buffer_size] = record
    
    -- если буфер полон, записываем
    if self.buffer_size >= self.max_buffer then
        self:write_batch()
    end
end

function StatsWriter:flush()
    self:write_batch()
end

return StatsWriter