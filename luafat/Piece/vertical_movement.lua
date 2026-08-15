local debounce = require("luafat.debounce") -- debounce()

local T = {}
T.__index = T

----------------
--  INTERNAL  --
----------------

-- Moves as far directly downward as possible without squishing. 
-- Returns whether it was successful as a booleen.
function T:instantDrop()
    local piece = self.piece
    local dropDistance = piece:_maxSingleDirectionMoveDistance("down")
    piece:_move(false, 0, dropDistance)
    return dropDistance > 0
end


------------------------
--  FOR USE IN Piece  --
------------------------

function T.new(piece)
    return setmetatable({
            piece = piece,
            softDropDebounceTimer = false -- For debounce()
    }, T)
end

-- Applies gravity if on the ground, otherwise increases the lock timer
-- TODO: Move all of this an it's exclusive functions to it's own file, and have config passed as an argument
function T:step(inputs, config, dt)
    local piece = self.piece

    -- Debounce soft drop input
    local debouncedSoftDrop
    self.softDropDebounceTimer, debouncedSoftDrop = debounce(self.softDropDebounceTimer, inputs.softDrop, dt, config.softDropRepeatRateSeconds, config.softDropRepeatDelaySeconds)


    -- Instant Drop & Hard Drop
    if inputs.lock or inputs.instantDrop then
        -- Move as far down as possible, store whether it moved
        local pieceMoved = self:instantDrop()

        -- Squish Drop
        if inputs.softDrop and piece:squish() then
            pieceMoved = true -- The initial squish implies downward movement
            repeat self:instantDrop() until not piece:squish() -- Keep Instant Dropping until it can't squish any further down
        end

        -- Locking
        if inputs.lock then
            -- Lock instantly during a Hard Drop
            piece:_onLockButtonPress() -- TODO: Rename
        elseif pieceMoved then
            -- Reset lock if the piece was moved down
            piece:_resetLock()
        else
            -- Piece didn't move, tick lock timer
            piece:_tickLockTimer(dt)
        end


    -- On Ground; Squishing & Lock Timer 
    -- TODO: Also this post-squish gravity cooldown needs to be reset, when? 
    elseif piece:_onGround() then
        if debouncedSoftDrop == "press" and piece:squish() then
            piece:_resetLock()
            piece:setFallTimer(config.fallPostSquishDelaySeconds, config.fallRateSeconds) -- Post-squish gravity cooldown
            piece.softDropDebounceTimer = config.softDropRepeatPostSquishDelaySeconds -- Manually set the delay until the next soft drop repeat
        -- TODO: Elseif for holding softdrop and (TODO) can squish that has a stopwatch of how long, then once it's past a (TODO) configured value do a squish and reset lock
            -- self:_resetLock()
            -- TODO: Add a little configurable cooldown for gravity after a squish 
        else
            -- TODO: Still on ground but squish was canceled, add squish timer to lock timer and reset squish timer
            piece:_tickLockTimer(dt)
        end


    -- Soft Drop
    elseif debouncedSoftDrop then
        piece:_move(false, 0, 1)
        piece:_resetFallTimer()
        piece:_resetLock() -- TODO: Is this line needed?


    -- Gravity
    elseif piece:_tickFallTimer(dt, config.fallRateSeconds) then
        piece:_move(false, 0, 1)
        piece:_resetLock()
    end
end


return T