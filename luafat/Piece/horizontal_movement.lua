local pulse = require("luafat.pulse")

local T = {}
T.__index = T



local function sign(x)
    return ( (x < 0) and -1) or 1
end




function T.new(piece)
    return setmetatable({
            moveBuffer = 0,

            -- self:_getDirection()
            leftElapsed = 0,
            rightElapsed = 0,

            -- self:_updateMoveBuffer()
            directionDebounce = false,

            -- self:step()
            piece = piece,
            lastDirection = false
    }, T)
end

----------------
--  INTERNAL  --
----------------

-- -1 for left, 1 for right, false for neither
function T:_getDirection(inputs, dt)
    local direction
    local left = inputs.left
    local right = inputs.right


    if left then
        self.leftElapsed = self.leftElapsed + dt
    else
        self.leftElapsed = 0
    end

    if right then
        self.rightElapsed = self.rightElapsed + dt
    else
        self.rightElapsed = 0
    end


    if left and right then
        -- Use the direction that has been held for longer. Use left if they are equal.
        if self.leftElapsed <= self.rightElapsed then
            direction = -1
        else
            direction = 1
        end
    else
        return (left and -1) or (right and 1)
    end
end

-- TODO: could this be cleaned up further?
function T:_updateBuffer(direction, lastDirection, dt, config)
    if not direction then
        self.directionDebounce = false
        self.moveBuffer = 0
        return
    end

    -- Clear autorepeat if direction changed
    if direction ~= lastDirection then
        self.directionDebounce = false
    end

    local autoRepeat
    self.directionDebounce, autoRepeat = pulse(self.directionDebounce, direction, dt, config.moveRepeatRateSeconds, config.moveRepeatDelaySeconds)

    if autoRepeat == "start" then
        self.moveBuffer = direction -- One column in new direction
    elseif autoRepeat == "repeat" then
        self.moveBuffer = self.moveBuffer + (config.moveRepeatDistance * direction) -- Add columns in direction based on config
    end
end

-- FIXME: Piece can exceed max lock actions by continuing to move even once it's too high
-- Returns the change in columns
-- TODO: Should accept an arg for max lockable actions it can take
function T:_movePieceWithBuffer(piece)
    if self.moveBuffer == 0 then
        return
    end

    local bufferSign = sign(self.moveBuffer)

    local directionString
    if sign(self.moveBuffer) == 1 then
        directionString = "right"
    else
        directionString = "left"
    end

    -- TODO: distance gets signed but groundedDistance does not?? They should either both be signed, or neither gets signed 
    local distance, groundedDistance = piece:_maxSingleDirectionMoveDistance(directionString, math.abs(self.moveBuffer))
    distance = distance * bufferSign

    if distance ~= 0 then
        piece:_move(false, distance)
        self.moveBuffer = self.moveBuffer - distance
    end

    return groundedDistance
end



------------------------
--  FOR USE IN Piece  --
------------------------

-- Returns lockable actions taken
-- TODO: should have a parameter for most lock actions it's allowed to take
function T:step(inputs, config, dt)
    local direction = self:_getDirection(inputs, dt)

    self:_updateBuffer(direction, self.lastDirection, dt, config)
    local lockActionsAdded = self:_movePieceWithBuffer(self.piece)

    self.lastDirection = direction

    return lockActionsAdded
end


return T