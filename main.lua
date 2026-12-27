-- Modules
local Player = require("src.Player")
local players

local network = require("lib.network")

--[[
local Touchcontrols = require("src.touch_controls")
local touchButtons
--]]


-- TODO: Should this be in love.load()?
local TIMEOUT_SECONDS = 10
local PING_FREQUENCY = 5 ---@type number How long to wait between sending a ping message to the server to kee pthe connection alive
local client = assert(network.newClient("connect", TIMEOUT_SECONDS, PING_FREQUENCY, "127.0.0.1", 40000))

function client.onRecieveMessage(...)
    local params = {...}
    local functionKey = params[1] -- The first param is used to determine what function to run
    table.remove(params, 1) -- The remaining params are passed into the function

    if functionKey == "garbage" then
        local column = params[1]
        for _,v in ipairs(players) do
            v:newGarbage(tonumber(column))
        end
    elseif functionKey == "attack" then
        for _,v in ipairs(players) do
            v:damage(tonumber(params[1]))
        end
    end
end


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

    --#region Temprary callback assignment
    for _, p in ipairs(players) do
        function p:onAttack(strength)
            client:send("attack", strength)
        end

        function p:onGarbageSend(column)
            client:send("garbage", column)
        end
    end
    --#endregion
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
    assert(client:update(dt))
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

    --#region print()
    for i,v in pairs(printList) do
        love.graphics.print(v, 0, i*20, 0, 2, 2)
    end
    --#endregion
end