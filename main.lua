--#region
local HOST_SERVER = true
local SERVER_ADDRESS = "127.0.0.1"
local SERVER_PORT = 40000
--#endregion


-- Modules
local Room = require("src.Room")
local GameServer = require("src.GameServer")

local server
if HOST_SERVER then
    server = GameServer.new(SERVER_ADDRESS, SERVER_PORT)
end

local room = Room.new(SERVER_ADDRESS, SERVER_PORT)
local room2 = Room.new(SERVER_ADDRESS, SERVER_PORT)

--[[
local Touchcontrols = require("src.touch_controls")
local touchButtons
--]]


--#region

local printList = {} ---@type string[]

---Redefining print so it outputs to the window, since I don't have access to the logs when testing on Android
---@param ... any?
function print(...)
    local message = {}
    for _,v in ipairs({...}) do
        table.insert(message, tostring(v))
    end

    table.insert(printList, os.clock() .. " " .. table.concat(message))
    if #printList > 20 then
        table.remove(printList, 1)
    end
end

--#endregion

function love.load()
end


function love.update(dt)
    if HOST_SERVER then server:update(dt) end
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
    love.graphics.setColor(1, 1, 1, 0.3)
    for i,v in pairs(printList) do
        love.graphics.print(v, 0, i*15, 0, 1.5, 1.5)
    end
    --#endregion
end