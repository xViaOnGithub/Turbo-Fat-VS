-- Modules
local Player = require("src.Player")
local players

--[[
local Touchcontrols = require("src.touch_controls")
local touchButtons
--]]



function love.load()
    players = {}

    table.insert(players, Player.new({
        left = "a",
        right = "d",
        rotate = "k",
        rotateReverse = "j",
        -- rotateFlip = "f",
        softDrop = "s",
        -- instantDrop = "l",
        lock = "w"
    }))
    table.insert(players, Player.new({
        left = "left",
        right = "right",
        rotate = "x",
        rotateReverse = "z",
        -- rotateFlip = "f",
        softDrop = "down",
        -- instantDrop = "c",
        lock = "up"
    }))
    table.insert(players, Player.new({
        left = "left",
        right = "right",
        rotate = "x",
        rotateReverse = "z",
        -- rotateFlip = "f",
        softDrop = "down",
        -- instantDrop = "c",
        lock = "up"
    }))

    --- PLACEHOLDER for a script that acts as a middleman between attacks
    players[1].opponent = players[2]
    players[2].opponent = players[1]

    --[[
    touchButtons = {
        left = Touchcontrols.newButton(0, 1, 25, -75, 50),
        right = Touchcontrols.newButton(0, 1, 125, -75, 50),
        down = Touchcontrols.newButton(0, 1, 75, -25, 50),
        up = Touchcontrols.newButton(0, 1, 75, -125, 50),

        rotate        = Touchcontrols.newButton(1, 1, -75, -75,  50),
        reverseRotate = Touchcontrols.newButton(1, 1, -25, -125, 50),
        flipRotate    = Touchcontrols.newButton(1, 1, -75, -125, 50)
    }
    --]]
end



function love.update(dt)
    for _,v in ipairs(players) do
        v:update(dt)
    end
end

function love.draw()
    for i, v in pairs(players) do
        v:draw((i-1)*400, 0)
    end

    -- FPS Meter
    love.graphics.setColor(1, 0, 0)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", 600, 30, (1 / 60) * 2000, 40) -- 60 fps line
    love.graphics.setColor(1, 1, 1)
    love.graphics.rectangle("fill", 600, 30, love.timer.getDelta() * 2000, 40)
    love.graphics.print("FPS: " .. love.timer.getFPS(), 600, 25)

    --[[
    -- Draw touch buttons
    for _, v in pairs(touchButtons) do
        v:draw()
    end
    --]]
end