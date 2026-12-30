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


-- local MasterPlayer = require("src.MasterPlayer")
local LocalPlayer = require("src.MasterPlayer.LocalPlayer")
local network = require("lib.network")


---@class Room
---@field canvas love.Canvas
---@field private players table<[integer, MasterPlayer]> -- TODO: Create a player class and tag this type as Player[]
---@field private client network_Client
---@field private clientId integer Numberic client ID assigned by the server
---@field private gameStarted true?
local Room = {}
Room.__index = Room


---@return Room
function Room.new()
    ---@class Room
    local self = setmetatable({
        canvas = love.graphics.newCanvas(800, 600), -- 2 Players
        players = {},
        client = assert(network.newClient("connect", 10, 5, "127.0.0.1", 40000)), -- TODO: Pass params into this isntead of using constants
    }, Room)

    function self.client.onRecieveMessage(...)
        local params = {...}
        local functionKey = params[1] -- The first param is used to determine what function to run
        table.remove(params, 1) -- The remaining params are passed into the function

        -- Recieved requested IDs to create LocalPlayers with 
        if functionKey == "YOUR NEW PLAYER IDS" then
            for _,newID in ipairs(params) do
                print(newID)
                self.players[newID] = LocalPlayer.new(self, {
                    left = "a",
                    right = "d",
                    rotate = "k",
                    rotateReverse = "j",
                    -- rotateFlip = "f",
                    softDrop = "s",
                    -- instantDrop = "l",
                    lock = "w"
                })
            end

        -- Players from another client joined the server; Make RemotePlayers for them
        elseif functionKey == "NEW PLAYERS JOINED" then
            error("TODO")

        --
        elseif functionKey == "PLAYERS LEFT" then
            for _,id in ipairs(params) do
                self.players[id] = nil
            end

        elseif functionKey == "START MATCH" then
            self.gameStarted = true
        end
    end

    --[[
    --#region Create players
    --#region MasterPlayers
    -- table.insert(self.players, MasterPlayer.new())
    -- table.insert(self.players, MasterPlayer.new())
    --#endregion
    --#region LocalPlayers
    table.insert(self.players, LocalPlayer.new(self, {
        left = "a",
        right = "d",
        rotate = "k",
        rotateReverse = "j",
        -- rotateFlip = "f",
        softDrop = "s",
        -- instantDrop = "l",
        lock = "w"
    }))
    table.insert(self.players, LocalPlayer.new(self, {
        left = "left",
        right = "right",
        rotate = "x",
        rotateReverse = "z",
        -- rotateFlip = "f",
        softDrop = "down",
        -- instantDrop = "c",
        lock = "up"
    }))
    --#endregion
    --#endregion
    --]]

    assert(self.client)

    -- Request player IDs from the server to create LocalPlayers
    self.client:send("REQUEST PLAYER IDS", 2)

    return self
end


---@param dt number dtime in seconds
function Room:update(dt)
    assert(self.client:update(dt)) -- TODO: Handle disconnects properly

    if self.gameStarted then
        --#region Update
        for _,v in pairs(self.players) do
            v:update(dt)
        end
        --#endregion


        --#region Update canvas
        self.canvas:renderTo(function()
            love.graphics.clear()
            love.graphics.print("test")

            -- TODO: Change player rendering to line up with it
            local x = 0
            for _,v in pairs(self.players) do
                love.graphics.draw(v.canvas, x, 0)
                x = x + 400
            end
        end)
        --#endregion
    else
        -- TODO: Pre-game setup
        self.canvas:renderTo(function()
            love.graphics.clear()
            love.graphics.print("Game hasn't started yet...")
        end)
    end
end


---TODO: Iterator should return whether the player is remote
---@param excludedPlayer? MasterPlayer Which player to skip when iterating; For when player needs to iterate other players.
---@return fun(): MasterPlayer?
function Room:eachPlayer(excludedPlayer)
    local k
    return function()
        local player
        k,player = next(self.players, k)

        -- Reroll if excludedPlayer 
        if excludedPlayer and player == excludedPlayer then
            k,player = next(self.players, k)
        end

        return player
    end
end


return Room