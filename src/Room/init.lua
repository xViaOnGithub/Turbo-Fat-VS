--TODO
-- Room will create/destroy players, which will be now called PlayerMaster and have two subclasses, LocalPlayer and RemotePlayer
-- RemotePlayers are similar to LocalPlayers, but when game event methods are ran on them, they are sent to another computer's LocalPlayer
-- Rooms will have their own load, update, and render functions for the main script.
-- They will also contain a client object and route network messages to players

-- IMPORTANT: Player game events will need to follow a scrict network-friendly syntax and possibly remain in one table of te Player, with MasterPlayer's version as it's index
-- The idea is that by doing this, calling a RemotePlayer's game event is doe the same way as calling a LocalPlayer's one


--[[ sample from player
for player, remote in room:eachPlayer do
    is player ~= self then
        player:damage(2)
    end
end
]]


local Player = require("src.Player")
local network = require("lib.network")


---@class Room
---@field canvas love.Canvas
---@field private players table[] -- TODO: Create a player class and tag this type as Player[]
---@field private client network_Client
local Room = {}
Room.__index = Room


---@return Room
function Room.new()
    local self = setmetatable({
        canvas = love.graphics.newCanvas(), -- TODO: set resolution
        players = {},
        client = assert(network.newClient("connect", 10, 5, "127.0.0.1", 40000)), -- TODO: Pass params into this isntead of using constants
    }, Room)

    --#region
    function self.client.onRecieveMessage(...)
        local params = {...}
        local functionKey = params[1] -- The first param is used to determine what function to run
        table.remove(params, 1) -- The remaining params are passed into the function

        if functionKey == "garbage" then
            local column = params[1]
            for _,v in ipairs(self.players) do
                v:newGarbage(tonumber(column))
            end
        elseif functionKey == "attack" then
            for _,v in ipairs(self.players) do
                v:damage(tonumber(params[1]))
            end
        end
    end

    --#endregion

    --#region OLD PLAYER CREATION (TODO: rewrite)
    table.insert(self.players, Player.new({
        left = "a",
        right = "d",
        rotate = "k",
        rotateReverse = "j",
        -- rotateFlip = "f",
        softDrop = "s",
        -- instantDrop = "l",
        lock = "w"
    }))
    table.insert(self.players, Player.new({
        left = "left",
        right = "right",
        rotate = "x",
        rotateReverse = "z",
        -- rotateFlip = "f",
        softDrop = "down",
        -- instantDrop = "c",
        lock = "up"
    }))

    assert(self.client)

    do -- Placeholder network receive callback assignment
        local client = self.client
        for _, p in ipairs(self.players) do
            function p:onAttack(strength)
                client:send("attack", strength)
            end

            function p:onGarbageSend(column)
                client:send("garbage", column)
            end
        end
    end

    return self
end


---@param dt number dtime in seconds
function Room:update(dt)
    --#region Update
    assert(self.client:update(dt)) -- TODO: Handle disconnects properly
    for _,v in ipairs(self.players) do
        v:update(dt)
    end
    --#endregion


    --#region Update canvas
    self.canvas:renderTo(function()
        love.graphics.clear()
        love.graphics.print("test")

        -- TODO: Change player rendering to line up with it
        for i,v in ipairs(self.players) do
            v:draw((i-1)*400, 0)
        end
    end)
    --#endregion
end


return Room