---@class MasterPlayer
---@field canvas love.Canvas 400x600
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


function MasterPlayer.new()
    local self = setmetatable({
    }, MasterPlayer)

    return self
end


---@param dt number Delta time in seconds
function MasterPlayer:update(dt)
end


return MasterPlayer