local pulse = require("src.puzzle.src.utils.pulse")

local T = {}
T.__index = T


----------------
--  INTERNAL  --
----------------

-- Returns success
-- Set shapeOffset to "flip" to change to the shape halfway across the shapes array (works with odd shape totals)
function T:rotate(shapeOffset, config)
    local piece = self.piece
    local lock = self.lock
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
        if ( (not upwardKick) or (piece.upwardKicks < config.maxUpwardKicks) ) and -- TODO: Pass config into this file instead of parsing the GameState
            piece:_move(false, offset.column, offset.row, nil, nil, newShape) then
            piece.upwardKicks = piece.upwardKicks + (upwardKick and 1 or 0) -- Track upward kicks
            if piece:_onGround() then lock:action() end
            return true
        end
    end

    -- No kicks or every kick failed
    return false
end

-- Returns whether to flip the piece from pressing the regular and reverse rotate buttons at the same time
-- There is a time window tis can be done within, and the piece will teleport back to where it was before the combo started upon success
-- TODO: Doesn't roll back the lock yet
function T:flipCombo(inputs, config, dt)
    local piece = self.piece


    if not (self.rotateElapsed or self.rotateReverseElapsed) then
        -- Store the current position and shape
        self.flipRollbackColumn = piece.column
        self.flipRollbackRow = piece.row
        self.flipRollbackShape = piece.shape
        self.flipRollbackUpwardKicks = piece.upwardKicks
    end


    if inputs.rotate then
        self.rotateElapsed = (self.rotateElapsed or 0) + dt
    else
        self.rotateElapsed = false
    end
    if inputs.rotateReverse then
        self.rotateReverseElapsed = (self.rotateReverseElapsed or 0) + dt
    else
        self.rotateReverseElapsed = false
    end


    if self.rotateElapsed and self.rotateReverseElapsed and
    self.rotateElapsed <= config.rotateFlipComboWindowSeconds and
    self.rotateReverseElapsed <= config.rotateFlipComboWindowSeconds then
        if not self.flipComboDebounce then
            self.flipComboDebounce = true

            -- Rollback the piece
            piece:_move(false, nil, nil, self.flipRollbackColumn, self.flipRollbackRow, self.flipRollbackShape)
            piece.upwardKicks = self.flipRollbackUpwardKicks

            return true -- Piece can now be flipped
        end
    else
        self.flipComboDebounce = false
    end
end



function T.initialize(piece)
    return setmetatable({
            piece = piece,
            config = piece.config,
            lock = piece.lock,

            -- Flip rollback
            rotateDownElapsed = 0,
            reverseRotateDownElapsed = 0,
            flipComboDebounce = false,
            flipRollbackColumn = 0,
            flipRollbackRow = 0,
            flipRollbackUpwardKicks = 0
    }, T)
end

------------------------
--  FOR USE IN Piece  --
------------------------

function T:step(inputs, dt, rotatePress, reverseRotatePress, flipRotatePress)
    local config = self.config

    if self:flipCombo(inputs, config, dt) then -- This is first because it needs to run every step to work properly; TODO: Separate this?
        self:rotate("flip", config)
    elseif flipRotatePress then
        self:rotate("flip", config)
    elseif rotatePress then
        self:rotate(1, config) -- Usually clockwise
    elseif reverseRotatePress then
        self:rotate(-1, config) -- Usually counter-clockwise
    end
end

return T