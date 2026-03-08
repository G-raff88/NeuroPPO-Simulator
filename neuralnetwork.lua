-- neuralnetwork.lua
local NeuralNetwork = {}
NeuralNetwork.__index = NeuralNetwork

function NeuralNetwork.new(layers)
    local self = setmetatable({}, NeuralNetwork)
    self.layers = {}
    self.hidden_state = {}
    
    for i = 1, #layers-1 do
        local layer = {
            w = self:randomMatrix(layers[i+1], layers[i]),
            b = self:randomVector(layers[i+1])
        }
        
        -- рекуррентные веса (только для скрытых слоёв)
        if i < #layers-1 then
            layer.w_h = self:randomMatrix(layers[i+1], layers[i+1])
            layer.b_h = self:randomVector(layers[i+1])
            self.hidden_state[i] = self:zeroVector(layers[i+1])
        else
            -- для выходного слоя нет рекуррентных весов
            layer.w_h = nil
            layer.b_h = nil
        end
        
        table.insert(self.layers, layer)
    end
    return self
end

function NeuralNetwork:zeroVector(len)
    local v = {}
    for i=1,len do
        v[i] = 0
    end
    return v
end

function NeuralNetwork:randomMatrix(rows, cols)
    local m = {}
    for i=1,rows do
        m[i] = {}
        for j=1,cols do
            -- Xavier инициализация
            local scale = math.sqrt(2 / (rows + cols))
            m[i][j] = (math.random() * 2 - 1) * scale
        end
    end
    return m
end

function NeuralNetwork:randomVector(len)
    local v = {}
    for i=1,len do
        v[i] = (math.random() * 2 - 1) * 0.1
    end
    return v
end

function NeuralNetwork:forward(inputs)
    local x = inputs
    
    for layer_idx, layer in ipairs(self.layers) do
        local new_x = {}
        
        -- прямой проход
        for i=1, #layer.w do
            local sum = layer.b[i]
            for j=1, #x do
                sum = sum + layer.w[i][j] * x[j]
            end
            
            -- добавляем рекуррентную связь (только если есть w_h)
            if layer.w_h and self.hidden_state[layer_idx] then
                for j=1, #self.hidden_state[layer_idx] do
                    sum = sum + layer.w_h[i][j] * self.hidden_state[layer_idx][j]
                end
            end
            
            -- Leaky ReLU для скрытых слоёв, tanh для выходного
            if layer_idx < #self.layers then
                new_x[i] = math.max(0.01 * sum, sum)
            else
                new_x[i] = math.tanh(sum)
            end
        end
        
        -- сохраняем скрытое состояние (только для слоёв с рекуррентными весами)
        if layer.w_h and self.hidden_state[layer_idx] then
            for i=1, #new_x do
                self.hidden_state[layer_idx][i] = self.hidden_state[layer_idx][i] * 0.5 + new_x[i] * 0.5
            end
        end
        
        x = new_x
    end
    
    return x
end

function NeuralNetwork:reset_memory()
    for i, state in ipairs(self.hidden_state) do
        if state then
            for j=1, #state do
                state[j] = 0
            end
        end
    end
end

function NeuralNetwork:mutate(rate, sigma)
    for _, layer in ipairs(self.layers) do
        -- мутация весов
        for i=1, #layer.w do
            for j=1, #layer.w[i] do
                if math.random() < rate then
                    layer.w[i][j] = layer.w[i][j] + (math.random()*2-1) * sigma
                end
            end
        end
        
        -- мутация bias
        if layer.b then
            for i=1, #layer.b do
                if math.random() < rate then
                    layer.b[i] = layer.b[i] + (math.random()*2-1) * sigma
                end
            end
        end
        
        -- мутация рекуррентных весов (если есть)
        if layer.w_h then
            for i=1, #layer.w_h do
                for j=1, #layer.w_h[i] do
                    if math.random() < rate then
                        layer.w_h[i][j] = layer.w_h[i][j] + (math.random()*2-1) * sigma
                    end
                end
            end
        end
        
        -- мутация рекуррентного bias (если есть)
        if layer.b_h then
            for i=1, #layer.b_h do
                if math.random() < rate then
                    layer.b_h[i] = layer.b_h[i] + (math.random()*2-1) * sigma
                end
            end
        end
    end
end

function NeuralNetwork:copy()
    local new = NeuralNetwork.new({})
    new.layers = {}
    new.hidden_state = {}
    
    for idx, layer in ipairs(self.layers) do
        local new_layer = {w={}, b={}}
        
        -- копируем веса
        for i, row in ipairs(layer.w) do
            new_layer.w[i] = {}
            for j, val in ipairs(row) do
                new_layer.w[i][j] = val
            end
        end
        
        -- копируем bias
        if layer.b then
            new_layer.b = {}
            for i, val in ipairs(layer.b) do
                new_layer.b[i] = val
            end
        end
        
        -- копируем рекуррентные веса (если есть)
        if layer.w_h then
            new_layer.w_h = {}
            for i, row in ipairs(layer.w_h) do
                new_layer.w_h[i] = {}
                for j, val in ipairs(row) do
                    new_layer.w_h[i][j] = val
                end
            end
        end
        
        if layer.b_h then
            new_layer.b_h = {}
            for i, val in ipairs(layer.b_h) do
                new_layer.b_h[i] = val
            end
        end
        
        -- инициализируем скрытое состояние для этого слоя
        if layer.w_h then
            new.hidden_state[idx] = new:zeroVector(#new_layer.w)
        end
        
        table.insert(new.layers, new_layer)
    end
    
    return new
end

return NeuralNetwork