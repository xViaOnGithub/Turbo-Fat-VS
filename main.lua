-- Modules
local Room = require("src.Room")
local room = Room.new()
local room2 = Room.new()

--[[
local Touchcontrols = require("src.touch_controls")
local touchButtons
--]]


--#region

local printList = {} ---@type string[]

---Redefining print so it outputs to the window, since I don't have access to the logs when testing on Android
---@param ... any?
function print(...)
    for _,v in ipairs({...}) do
        table.insert(printList, tostring(v))

        if #printList > 20 then
            table.remove(printList, 1)
        end
    end
end

--#endregion

function love.load()
end

function love.keypressed(key, _, isRepeat)
    ---#region DEBUG
    if key == "f1" and not isRepeat then
        -- Close TCP connection on demand
        players[1].connection:disconnect()
    elseif key == "f2" and not isRepeat then
        -- Directly send a trailing message to test partial message receiving
        players[1].connection.connection:send("test")
    end
    ---#endregion
end


function love.update(dt)
    room:update(dt)
    room2:update(dt)
end

function love.draw()
    love.graphics.draw(
        room.canvas, 0, 0, 0,
        love.graphics.getWidth() / room.canvas:getWidth(),  -- Screen Width
        love.graphics.getHeight() / room.canvas:getHeight() / 2 -- 1/2 Screen Height
    )
    love.graphics.draw(
        room2.canvas, 0, love.graphics.getHeight() / 2, 0,
        love.graphics.getWidth() / room.canvas:getWidth(),  -- Screen Width
        love.graphics.getHeight() / room.canvas:getHeight() / 2 -- 1/2 Screen Height
    )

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

    --#region print()
    for i,v in pairs(printList) do
        love.graphics.print(v, 0, i*20, 0, 2, 2)
    end
    --#endregion
end