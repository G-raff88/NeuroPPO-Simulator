-- neuralnetwork.lua
local NeuralNetwork = {}
NeuralNetwork.__index = NeuralNetwork

function NeuralNetwork.new(layers)
    local self = setmetatable({}, NeuralNetwork)
    self.layers = {}
    for i = 1, #layers-1 do
        table.insert(self.layers, {
            w = self:randomMatrix(layers[i+1], layers[i]),
            b = self:randomVector(layers[i+1])
        })
    end
    return self
end

function NeuralNetwork:randomMatrix(rows, cols)
    local m = {}
    for i=1,rows do
        m[i] = {}
        for j=1,cols do
            m[i][j] = math.random() * 2 - 1
        end
    end
    return m
end

function NeuralNetwork:randomVector(len)
    local v = {}
    for i=1,len do
        v[i] = math.random() * 2 - 1
    end
    return v
end

function NeuralNetwork:forward(inputs)
    local x = inputs
    for _, layer in ipairs(self.layers) do
        local new_x = {}
        for i=1, #layer.w do
            local sum = layer.b[i]
            for j=1, #x do
                sum = sum + layer.w[i][j] * x[j]
            end
            new_x[i] = math.tanh(sum)  -- нелинейность
        end
        x = new_x
    end
    return x
end

function NeuralNetwork:mutate(rate, sigma)
    for _, layer in ipairs(self.layers) do
        for i=1, #layer.w do
            for j=1, #layer.w[i] do
                if math.random() < rate then
                    layer.w[i][j] = layer.w[i][j] + (math.random()*2-1) * sigma
                end
            end
            if math.random() < rate then
                layer.b[i] = layer.b[i] + (math.random()*2-1) * sigma
            end
        end
    end
end

function NeuralNetwork:copy()
    local new = NeuralNetwork.new({})
    new.layers = {}
    for _, layer in ipairs(self.layers) do
        local new_layer = {w={}, b={}}
        for i, row in ipairs(layer.w) do
            new_layer.w[i] = {}
            for j, val in ipairs(row) do
                new_layer.w[i][j] = val
            end
        end
        for i, val in ipairs(layer.b) do
            new_layer.b[i] = val
        end
        table.insert(new.layers, new_layer)
    end
    return new
end

return NeuralNetwork