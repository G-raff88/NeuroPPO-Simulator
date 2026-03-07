-- main.lua
local config = require("config")
local World = require("world")

local world_evo, world_ppo
local timeScale = 1.0

function love.load()
    local w, h = love.graphics.getDimensions()
    world_evo = World.new(w/2, h, config.evolution)
    world_ppo = World.new(w/2, h, config.ppo)
end

function love.update(dt)
    world_evo:update(dt * timeScale)
    world_ppo:update(dt * timeScale)
end

function love.draw()
    local w, h = love.graphics.getDimensions()
    love.graphics.setColor(1,1,1)
    love.graphics.line(w/2, 0, w/2, h)

    love.graphics.setScissor(0, 0, w/2, h)
    world_evo:draw(0, 0)
    love.graphics.setScissor(w/2, 0, w/2, h)
    world_ppo:draw(w/2, 0)
    love.graphics.setScissor()
    
    -- отображение текущего множителя времени
    love.graphics.setColor(1,1,0)
    love.graphics.print("Time scale: " .. string.format("%.2f", timeScale) .. "x", 10, 40)
end

function love.keypressed(key)
    if key == "=" or key == "+" then
        timeScale = math.min(5.0, timeScale + 0.25)
    elseif key == "-" or key == "_" then
        timeScale = math.max(0.25, timeScale - 0.25)
    end
end