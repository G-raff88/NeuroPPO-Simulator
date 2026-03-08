-- ppo.lua
local PPO = {}
PPO.__index = PPO

function PPO.new(agents, config)
    local self = setmetatable({}, PPO)
    self.agents = agents
    self.config = config
    self.step_counter = 0
    self.episode_length = config.episode_length or 300
    
    -- PPO параметры
    self.gamma = config.gamma or 0.99
    self.epsilon = config.epsilon or 0.2
    self.learning_rate = config.learning_rate or 0.01
    self.epochs = config.epochs or 5
    self.batch_size = config.batch_size or 32
    
    -- память для каждого агента
    self.memory = {}
    for i = 1, #agents do
        self.memory[i] = {
            states = {},
            actions = {},
            rewards = {},
            log_probs = {},
            dones = {}
        }
    end
    
    return self
end

function PPO:store_transition(agent_idx, state, action, reward, log_prob, done)
    local mem = self.memory[agent_idx]
    table.insert(mem.states, state)
    table.insert(mem.actions, action)
    table.insert(mem.rewards, reward)
    table.insert(mem.log_probs, log_prob)
    table.insert(mem.dones, done)
end

function PPO:compute_returns(rewards, dones)
    local returns = {}
    local R = 0
    for i = #rewards, 1, -1 do
        R = rewards[i] + self.gamma * R * (1 - (dones[i] and 1 or 0))
        returns[i] = R
    end
    return returns
end

function PPO:update_agent(agent, mem)
    if #mem.states < 10 then return end  -- недостаточно данных
    
    -- вычисляем returns
    local returns = self:compute_returns(mem.rewards, mem.dones)
    
    -- нормализация returns
    local mean, std = 0, 1
    for _, r in ipairs(returns) do
        mean = mean + r
    end
    mean = mean / #returns
    for _, r in ipairs(returns) do
        std = std + (r - mean)^2
    end
    std = math.sqrt(std / #returns)
    if std < 0.1 then std = 1 end
    
    -- PPO обновление
    for epoch = 1, self.epochs do
        -- случайный батч
        local indices = {}
        for i = 1, #mem.states do
            table.insert(indices, i)
        end
        for i = #indices, 2, -1 do
            local j = math.random(i)
            indices[i], indices[j] = indices[j], indices[i]
        end
        
        -- обучаем на батчах
        for start_idx = 1, #indices, self.batch_size do
            local end_idx = math.min(start_idx + self.batch_size - 1, #indices)
            
            for b = start_idx, end_idx do
                local i = indices[b]
                local state = mem.states[i]
                local old_action = mem.actions[i]
                local old_log_prob = mem.log_probs[i]
                local advantage = (returns[i] - mean) / std
                
                -- текущая политика
                local outputs = agent.brain:forward(state)
                local mean_action = {outputs[1], outputs[2]}
                local log_std = -0.5  -- фиксированная дисперсия
                
                -- вероятность действия при текущей политике
                local new_log_prob = 0
                for a = 1, 2 do
                    local diff = old_action[a] - mean_action[a]
                    new_log_prob = new_log_prob - 0.5 * (diff * diff) / math.exp(log_std * 2) - log_std
                end
                
                -- PPO clip
                local ratio = math.exp(new_log_prob - old_log_prob)
                local clipped_ratio = math.max(math.min(ratio, 1 + self.epsilon), 1 - self.epsilon)
                local loss = -math.min(ratio * advantage, clipped_ratio * advantage)
                
                -- градиентный шаг (упрощённо через мутацию)
                if loss > 0.1 then
                    agent.brain:mutate(0.1, 0.01 * loss)
                end
            end
        end
    end
end

function PPO:step(world)
    self.step_counter = self.step_counter + 1
    
    -- собираем опыт
    for idx, agent in ipairs(self.agents) do
        -- получаем состояние
        local nearest = agent:getNearestToroidal(world)
        local state = {
            nearest.dist / 200,
            nearest.type,
            agent.energy / agent.config.start_energy,
            nearest.angle / math.pi
        }
        
        -- действие
        local outputs = agent.brain:forward(state)
        local action = {outputs[1], outputs[2]}
        
        -- log_prob (упрощённо)
        local log_prob = - (outputs[1]^2 + outputs[2]^2) / 2
        
        -- награда
        local reward = 0
        if agent.energy > agent.last_energy then
            reward = reward + (agent.energy - agent.last_energy)
        end
        if agent.energy < agent.last_energy then
            reward = reward - (agent.last_energy - agent.energy) * 0.5
        end
        agent.last_energy = agent.energy
        
        -- сохраняем
        self:store_transition(idx, state, action, reward, log_prob, agent.energy <= 0)
    end
    
    -- обновление в конце эпизода
    if self.step_counter >= self.episode_length then
        for idx, agent in ipairs(self.agents) do
            self:update_agent(agent, self.memory[idx])
            -- очищаем память
            self.memory[idx] = {
                states = {},
                actions = {},
                rewards = {},
                log_probs = {},
                dones = {}
            }
            -- ресет агента
            agent.energy = self.config.start_energy
            agent.last_energy = agent.energy
            agent.x = math.random(10, world.width-10)
            agent.y = math.random(10, world.height-10)
        end
        self.step_counter = 0
    end
end

return PPO