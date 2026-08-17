local pulse = require("luafat.pulse")

local T = {}
T.__index = T

----------------
--  INTERNAL  --
----------------

-- Moves as far directly downward as possible without squishing
-- Returns whether it moved as a booleen
function T:instantDrop()
    local piece = self.piece
    local dropDistance = piece:_maxSingleDirectionMoveDistance("down")
    piece:_move(false, 0, dropDistance)
    return dropDistance > 0
end

-- Returns success
-- Assumes it starts on the ground
-- TODO: Optimize by only checking units when absolutely necessary (not running a full move every time--maybe check if each unit along the bottom is unblocked, seprately from the permanent block?)
-- TODO: Test dryRun and make sure it works
function T:squish(dryRun, column, row)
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
        elseif piece:_move(dryRun, 0, tryDistance, column, row) then
            return tryDistance
        end

        tryDistance = tryDistance + 1
    end
end

function T:tickFallTimer(dt, fallRate)
    local result
    self.fallTimer, result = pulse(self.fallTimer, fallRate, dt, fallRate)
    return result == "repeat"
    --[[
    self.fallTimer = self.fallTimer - dt
    if fallRate and self.fallTimer <= 0 then
        self.fallTimer = self.fallTimer + fallRate
        return true
    end
    return false
    --]]
end


------------------------
--  FOR USE IN Piece  --
------------------------

function T.new(piece)
    return setmetatable({
            piece = piece,

            -- For pulse()
            softDropDebounceTimer = false,
            fallTimer = false
    }, T)
end

function T:step(inputs, config, dt)
    local piece = self.piece

    -- Debounce soft drop input
    local debouncedSoftDrop
    self.softDropDebounceTimer, debouncedSoftDrop = pulse(self.softDropDebounceTimer, inputs.softDrop, dt, config.softDropRepeatRateSeconds, config.softDropRepeatDelaySeconds)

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
            piece:manualLock()
        elseif pieceMoved then
            -- Reset lock if the piece was moved down
            piece:_resetLock()
        else
            -- Piece didn't move, tick lock timer
            piece:_tickLockTimer(dt)
        end

    -- On Ground
    -- TODO: Also this post-squish gravity cooldown needs to be reset, when? 
    elseif piece:_onGround() then
        -- Instant Squish
        if debouncedSoftDrop == "start" and self:squish() then
            piece:_resetLock()
            self.fallTimer = config.fallPostSquishDelaySeconds
            self.softDropDebounceTimer = config.softDropRepeatPostSquishDelaySeconds -- Manually set the delay until the next soft drop repeat
        -- TODO: Elseif for holding softdrop and (TODO) can squish that has a stopwatch of how long, then once it's past a (TODO) configured value do a squish and reset lock
            -- TODO same as above (maybe this could be merged into instant squish's if loop?)
        else
            -- TODO: Still on ground but squish was canceled, add squish timer to lock timer and reset squish timer-- wait no actually this should be separate from locking entirely and just when not squishing
            piece:_tickLockTimer(dt)
        end

    -- Piece is floating
    else
        -- Soft Drop
        if debouncedSoftDrop then
            piece:_move(false, 0, 1)
            self.fallTimer = config.fallRateSeconds
            piece:_resetLock()
        end

        -- Gravity
        if self:tickFallTimer(dt, config.fallRateSeconds) then
            piece:_move(false, 0, 1)
            piece:_resetLock()
        end
    end
end

--  WIP
-- Returns how far the piece could move with a squish drop
function T:getSquishDropDistance()
    return 3 -- PLACEHOLDER
end

return T