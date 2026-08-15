local debounce = require("luafat.debounce") -- debounce()

local T = {}
T.__index = T

----------------
--  INTERNAL  --
----------------

--------------------- MOVEMENT --

-- Moves as far directly downward as possible without squishing. 
-- Returns whether it was successful as a booleen.
function T:instantDrop()
    local piece = self.piece
    local dropDistance = piece:_maxSingleDirectionMoveDistance("down")
    piece:_move(false, 0, dropDistance)
    return dropDistance > 0
end

-- Returns success
-- TODO: return squish distance?
-- TODO: Optimize by only checking units when absolutely necessary (not running a full move every time--maybe check if each unit along the bottom is unblocked, seprately from the permanent block?)
-- TODO: Test dryRun and make sure it works
function T:squish(dryRun)
    local piece = self.piece
    local game = piece.game

    local edgeUnits = piece:_getEdgeUnits("down")
    local tryDistance = 1
    local blocked = {}

    while true do
        local allBlocked = true
        for k,v in pairs(edgeUnits) do
            if not blocked[k] then
                allBlocked = false

                local gridUnit = game:_getGridUnit(v.row + tryDistance, v.column) -- TODO: Keep this separate so it can be queried for flags later
                blocked[k] = gridUnit ~= false
            end
        end

        if allBlocked then
            return nil
        elseif piece:_move(dryRun, 0, tryDistance) then
            return tryDistance
        end

        tryDistance = tryDistance + 1
    end
end


--------------------- GRAVITY --

-- Returns whether the piece has fallen enough to move down
function T:tickFallTimer(dt, fallRate)
    self.fallTimer = self.fallTimer + dt
    if fallRate and self.fallTimer >= fallRate then
        self.fallTimer = self.fallTimer - fallRate
        return true
    end
    return false
end

-- TODO: Is this used enough to justify itself
function T:resetFallTimer()
    self.fallTimer = 0
end

-- TODO: Make fall timer an actual timer that counts down so this can be replaces with a simple = statement, removing the fallRate arg in the process
function T:setFallTimer(seconds, fallRate)
    self.fallTimer = fallRate - seconds
end

------------------------
--  FOR USE IN Piece  --
------------------------

function T.new(piece)
    return setmetatable({
            piece = piece,
            softDropDebounceTimer = false, -- For debounce()
            fallTimer = 0, -- Counts up TODO Needs a new name, and to count DOWN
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
        if inputs.softDrop and self:squish() then
            pieceMoved = true -- The initial squish implies downward movement
            repeat self:instantDrop() until not self:squish() -- Keep Instant Dropping until it can't squish any further down
        end

        -- Locking
        if inputs.lock then
            -- Lock instantly during a Hard Drop
            piece:_onLockButtonPress() -- TODO: Rename, also it's only used here so maybe just move it right into here?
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
        if debouncedSoftDrop == "press" and self:squish() then
            piece:_resetLock()
            self:setFallTimer(config.fallPostSquishDelaySeconds, config.fallRateSeconds) -- Post-squish gravity cooldown
            piece.softDropDebounceTimer = config.softDropRepeatPostSquishDelaySeconds -- Manually set the delay until the next soft drop repeat
        -- TODO: Elseif for holding softdrop and (TODO) can squish that has a stopwatch of how long, then once it's past a (TODO) configured value do a squish and reset lock
            -- TODO same as above (maybe this could be merged into instant squish's if loop?)
        else
            -- TODO: Still on ground but squish was canceled, add squish timer to lock timer and reset squish timer
            piece:_tickLockTimer(dt)
        end


    -- TODO: The final two conditions share code, maybe merge them under `else`?

    -- Soft Drop
    elseif debouncedSoftDrop then
        piece:_move(false, 0, 1)
        self:resetFallTimer()
        piece:_resetLock() -- TODO: Is this line needed?


    -- Gravity
    elseif self:tickFallTimer(dt, config.fallRateSeconds) then
        piece:_move(false, 0, 1)
        piece:_resetLock()
    end
end


return T