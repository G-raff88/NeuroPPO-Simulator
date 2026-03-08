-- main.lua
local config = require("config")
local World = require("world")

local worlds = {}
local timeScale = 1.0
local cols = 3  -- 3 колонки
local rows = 2  -- 2 строки
world_counter = 0  -- глобальный счётчик для имён файлов

function love.load()
    -- Устанавливаем размер окна на весь экран или задаём конкретный большой размер
    love.window.setMode(1800, 1200, {resizable = true, vsync = false})
    -- Альтернатива: полноэкранный режим
    -- love.window.setFullscreen(true)
    
    recreate_worlds()
end

function love.resize(w, h)
    -- При изменении размера окна пересоздаём миры с новыми размерами
    recreate_worlds()
end

function recreate_worlds()
    local w, h = love.graphics.getDimensions()
    local world_width = w / cols
    local world_height = h / rows
    world_counter = 0  -- сбрасываем счётчик
    
    worlds = {
        -- Строка 1: Эволюция
        World.new(world_width, world_height, config.evo_normal),   -- колонка 1
        World.new(world_width, world_height, config.evo_low),      -- колонка 2
        World.new(world_width, world_height, config.evo_dynamic),  -- колонка 3
        
        -- Строка 2: PPO
        World.new(world_width, world_height, config.ppo_normal),   -- колонка 1
        World.new(world_width, world_height, config.ppo_low),      -- колонка 2
        World.new(world_width, world_height, config.ppo_dynamic)   -- колонка 3
    }
end

function love.update(dt)
    for _, world in ipairs(worlds) do
        world:update(dt * timeScale)
    end
end

function love.draw()
    local w, h = love.graphics.getDimensions()
    local world_width = w / cols
    local world_height = h / rows
    
    -- Рисуем все миры
    for i, world in ipairs(worlds) do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local x = col * world_width
        local y = row * world_height
        
        love.graphics.setScissor(x, y, world_width, world_height)
        world:draw(x, y)
    end
    love.graphics.setScissor()
    
    -- Отображение множителя времени
    love.graphics.setColor(1, 1, 0)
    love.graphics.setFont(love.graphics.newFont(18))
    love.graphics.print("Time scale: " .. string.format("%.2f", timeScale) .. "x (+/−)", 20, 20)
    
    -- Подписи колонок
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(love.graphics.newFont(20))
    love.graphics.print("NORMAL", w/6 - 40, 50)
    love.graphics.print("LOW (20%)", w/2 - 50, 50)
    love.graphics.print("DYNAMIC", w*5/6 - 45, 50)
    
    -- Подписи строк
    love.graphics.setColor(0.5, 1, 0.5)
    love.graphics.print("EVOLUTION", 20, h/2 - 30)
    love.graphics.setColor(0.3, 0.8, 1)
    love.graphics.print("PPO", 20, h - 50)
    
    -- Инструкция
    love.graphics.setColor(1, 1, 0, 0.7)
    love.graphics.setFont(love.graphics.newFont(14))
    love.graphics.print("E - export stats | R - reset | S - save CSV | +/- - speed | F - fullscreen", w - 550, 20)
end

function love.keypressed(key)
    if key == "=" or key == "+" then
        timeScale = math.min(5.0, timeScale + 0.25)
    elseif key == "-" or key == "_" then
        timeScale = math.max(0.25, timeScale - 0.25)
    elseif key == "e" or key == "E" then
        for i, world in ipairs(worlds) do
            local filename = string.format("world_%d_%s.csv", i, world.config.method)
            world.stats_collector:export(filename)
        end
        print("All stats exported!")
    elseif key == "s" or key == "S" then
        -- принудительное сохранение CSV
        for _, world in ipairs(worlds) do
            if world.stats_writer then
                world.stats_writer:flush()
            end
        end
        print("CSV stats saved to files!")
    elseif key == "r" or key == "R" then
        recreate_worlds()
        print("All worlds reset!")
    elseif key == "f" or key == "F" then
        -- Переключение полноэкранного режима
        love.window.setFullscreen(not love.window.getFullscreen())
    end
end

function love.quit()
    -- сохраняем все буферы при выходе
    for _, world in ipairs(worlds) do
        if world.stats_writer then
            world.stats_writer:flush()
        end
    end
    print("All stats saved!")
end