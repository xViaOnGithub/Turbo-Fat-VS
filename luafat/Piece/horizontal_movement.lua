local debounce = require("luafat.debounce") -- debounce()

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
    self.directionDebounce, autoRepeat = debounce(self.directionDebounce, direction, dt, config.moveRepeatRateSeconds, config.moveRepeatDelaySeconds)

    if autoRepeat == "press" then
        self.moveBuffer = direction -- One column in new direction
    elseif autoRepeat == "repeat" then
        self.moveBuffer = self.moveBuffer + (config.moveRepeatDistance * direction) -- Add columns in direction based on config
    end
end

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

    local distance, groundedDistance = piece:_maxSingleDirectionMoveDistance(directionString, math.abs(self.moveBuffer))

    if distance > 0 then
        piece:_move(false, distance * bufferSign)
        piece:_lockAction(groundedDistance,  true)

        self.moveBuffer = self.moveBuffer - (distance * bufferSign)
    end
end



------------------------
--  FOR USE IN Piece  --
------------------------

-- TODO: Flag to skip actually moving and just calculate buffer
function T:step(inputs, config, dt)
    local direction = self:_getDirection(inputs, dt)

    self:_updateBuffer(direction, self.lastDirection, dt, config)
    self:_movePieceWithBuffer(self.piece)

    self.lastDirection = direction
end


return T