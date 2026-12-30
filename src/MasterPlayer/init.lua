---@class MasterPlayer
---@field canvas love.Canvas 400x600
---@field id integer Numberic ID assigned by the server 
local MasterPlayer = {
    canvas = love.graphics.newCanvas(400, 600),
}
MasterPlayer.__index = MasterPlayer


-- Default canvas
MasterPlayer.canvas:renderTo(function()
    -- Big translucent rectangle
    love.graphics.setColor(1, 1, 1, 0.5) -- 50% Translucent White
    love.graphics.rectangle("fill", 0, 0, 400, 600)
    -- Text "MasterPlayer canvas" on black backround in corner
    love.graphics.setColor(0, 0, 0) -- Black
    love.graphics.rectangle("fill", 0, 0, 130, 15)
    love.graphics.setColor(1, 1, 1) -- White
    love.graphics.print("MasterPlayer canvas")
end)


---@param id integer Numberic ID assigned by the server
function MasterPlayer.new(id)
    local self = setmetatable({
        id = id
    }, MasterPlayer)

    return self
end


---@param dt number Delta time in seconds
function MasterPlayer:update(dt)
    -- print("MasterPlayer ", self.id, " had update method called with dtime", dt)
end


--- Meant to be called by other players
---@param eventName string
---@param ... string|any Extra event params. All will be converted into strings with the rules of `tostring()`.
function MasterPlayer:event(eventName, ...)
    print("MasterPlayer (", self, ") recieved game event \"", eventName, " with params ", ...)
end


return MasterPlayer