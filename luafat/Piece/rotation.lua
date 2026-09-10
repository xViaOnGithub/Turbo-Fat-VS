-- local pulse = require("luafat.pulse")

local T = {}
T.__index = T


----------------
--  INTERNAL  --
----------------

-- Returns success
-- Set shapeOffset to "flip" to change to the shape halfway across the shapes array (works with odd shape totals)
function T:rotate(shapeOffset)
    local piece = self.piece
    local shapesCount = #piece.type.shapes

    if shapeOffset == "flip" then
        local half = shapesCount / 2
        if shapesCount % 2 == 0 then
            shapeOffset = shapesCount / 2
        elseif self.shape > half then
            shapeOffset = math.ceil(half)
        else
            shapeOffset = math.floor(half)
        end
    end

    -- Wrap around the shapes array if the new shape is below 1 or higher than the total amount of shapes
    local newShape = (piece.shape + shapeOffset) % shapesCount
    if newShape == 0 then
        newShape = shapesCount
    end

    -- Try kick tables, return true if any kick works
    for _, offset in pairs(piece.type:getKicks(piece.shape, newShape)) do
        local upwardKick = offset.row < 0
        if ( (not upwardKick) or (piece.upwardKicks < piece.game.config.maxUpwardKicks) ) and -- TODO: Pass config into this file instead of parsing the GameState
            piece:_move(false, offset.column, offset.row, nil, nil, newShape) then
            piece.upwardKicks = piece.upwardKicks + (upwardKick and 1 or 0) -- Track upward kicks
            if piece:_onGround() then
                piece:_lockAction()
            end

            return true
        end
    end

    -- No kicks or every kick failed
    return false
end


------------------------
--  FOR USE IN Piece  --
------------------------

function T.new(piece)
    return setmetatable({
            piece = piece
    }, T)
end

--[[ TODO LIST
- should handle inputs on it's own
- should just take config, inputs, and maybe dt
- needs flip rollback (window equivalent to 7ish frames at 60fps, also needs to be configurable)
]]
function T:step(rotatePress, reverseRotatePress, flipRotatePress)
    if flipRotatePress or (rotatePress and reverseRotatePress) then
        self:rotate("flip")
    elseif rotatePress then
        self:rotate(1) -- Usually clockwise
    elseif reverseRotatePress then
        self:rotate(-1) -- Usually counter-clockwise
    end
end

return T