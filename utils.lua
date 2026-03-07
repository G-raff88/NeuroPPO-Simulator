-- utils.lua
local M = {}

-- обычное евклидово расстояние
function M.dist(x1, y1, x2, y2)
    return math.sqrt((x1-x2)^2 + (y1-y2)^2)
end

-- тороидальное расстояние (с учётом зацикливания мира)
function M.toroidalDist(x1, y1, x2, y2, w, h)
    local dx = math.abs(x1 - x2)
    local dy = math.abs(y1 - y2)
    
    -- кратчайшее расстояние с учётом переноса через границы
    dx = math.min(dx, w - dx)
    dy = math.min(dy, h - dy)
    
    return math.sqrt(dx^2 + dy^2)
end

-- функция для тороидального перемещения (зацикливание)
function M.wrap(value, min, max)
    local range = max - min
    if range == 0 then return min end
    value = (value - min) % range
    return value + min
end

-- utils.lua (добавить)
function M.toroidalDelta(x1, y1, x2, y2, w, h)
    local dx = x2 - x1
    local dy = y2 - y1
    
    -- корректировка для кратчайшего пути через границы
    if dx > w/2 then dx = dx - w
    elseif dx < -w/2 then dx = dx + w end
    
    if dy > h/2 then dy = dy - h
    elseif dy < -h/2 then dy = dy + h end
    
    return dx, dy
end

return M