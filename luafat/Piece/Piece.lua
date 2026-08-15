-- TODO Just get rid of the levels thing...

local registry = require("luafat.registry")
local debounce = require("luafat.debounce") -- TODO remove if it is not still used after this file a split into multiple files.

local horizontalMovement = require("luafat.Piece.horizontal_movement")
-----------------------
--  HELPER FUNCTIONS --
-----------------------

--[[
-- DEBUG
local function printTableToError(tbl)
    local entries = {}
    for k, v in pairs(tbl) do
        table.insert(entries, tostring(k) .. " = " .. tostring(v))
    end
    error("\n" .. table.concat(entries, "\n"), 2)
end
]]

-- TODO: local function for getting the sign of a number
--[[
function(x)
    return (x > 0 and 1) or (x < 0 and -1) or 0
end

]]


-----------------------
--                   --
-----------------------


local Piece = {}
Piece.__index = Piece


function Piece.new(gameStatePrivate, pieceType)
    local self = {
        -- TODO: Do these have a level? If so, it should be 3.
        shape       = 1,
        row         = 1,
        column      = 1,

        -- == LEVEL 3: BASIC ACTIONS ==
        lockTimer = 0, -- Counts up
        lockActions = 0, -- Counts up
        lockButton = false,

        -- Piece:_tickFallTimer()
        fallTimer = 0, -- Counts up TODO Needs a new name, since it counts up

        -- == LEVEL 2 ==
        -- Piece:_resetUpwardKicksIfLowestRowSoFar()
        furthestRow  = 0, -- The highest row number (lowest on the board) the piece has ended a step on. upwardKicks is reset whenever it increases.

        -- TODO: What level is this ACTUALLY?
        upwardKicks  = 0 -- Counts up every time a successful rotation kick moves the piece upwards. Reset when the piece moves further down than it has before. TODO: Should the (control of the) varible itself be level 3?
    }

    -- Pointers
    self.game = gameStatePrivate                          -- Pointer to the GameState that created it
    self.type = registry[pieceType]                -- Private data of it's PieceType

    -- Owned by self._dropOrApplyGravityOrIncreaseLockTimer()
    self.softDropDebounceTimer = 0

    -- TODO: Everything above this line can be defined in one setmetatable function, and then the line below can ran after
    self.horizontalMovement = horizontalMovement.new(self)

    setmetatable(self, Piece)
    return self
end


-- TODO: each level should have its own separate variables (level 4 should have none), and should only call the functions in the same level or previous level


-- == GETTERS & QUERIES ==
-- Doesn't have/change any data of it's own, can be used by 2 and 3

-- A wrapper for PieceType:getUnits() that defaults to passing the state of this piece into it.
function Piece:_getUnits(column, row, shape)
    return self.type:getUnits(
        shape or self.shape,
        column or self.column,
        row or self.row)
end

-- Direction is "down", "left", or "right"
-- Assumes higher row indexes are down, and higher column indexes are right
-- Direction is "down", "left", or "right"
-- TODO: Can be further optimized by tracking the size of overhangs to skip certain units after the piece has moved far enough that the overhang has make it to a grid unit that another piece unit occupied
-- TODO: Should this be moved to PieceType? or not?
function Piece:_getEdgeUnits(edge)
    local units = self:_getUnits()

    local rowOffset = 0
    local colOffset = 0

    if edge == "down" then
        rowOffset = 1
    elseif edge == "left" then
        colOffset = -1
    elseif edge == "right" then
        colOffset = 1
    else
        error('bad arg #1: expected "left", "right", or "down"; got ' .. tostring(edge), 2)
    end

    -- Fast lookup map to check if a neighbor unit exists in the piece
    local unitMap = {}
    for _, u in ipairs(units) do
        unitMap[u.row] = unitMap[u.row] or {}
        unitMap[u.row][u.column] = true
    end

    local output = {}

    -- A unit is an edge unit if there is NO unit directly adjacent to it in the target direction
    for _, u in ipairs(units) do
        local neighborRow = u.row + rowOffset
        local neighborCol = u.column + colOffset

        local hasNeighbor = unitMap[neighborRow] and unitMap[neighborRow][neighborCol]

        if not hasNeighbor then
            table.insert(output, { row = u.row, column = u.column })
        end
    end

    return output
end


function Piece:_isLocked()
    return self.lockButton or self.lockTimer >= self.game.config.lockDelaySeconds or self.lockActions >= self.game.config.maxLockActions
end



-- == LEVEL 3: BASIC ACTIONS ==

-- Assumes the piece fits in it's current position
-- Limit is a natural number
-- TODO: Can be further optimized, see comment on self:_getEdgeUnits()
-- TODO: New args: column, row, noOffset
-- TODO: argument to argument to skip (or to include?) grounded distance check
function Piece:_maxSingleDirectionMoveDistance(direction, limit)
    limit = limit or math.huge

    local columnOffset = 0
    local rowOffset = 0

    if direction == "left" then
        columnOffset = -1
    elseif direction == "right" then
        columnOffset = 1
    elseif direction == "down" then
        rowOffset = 1
    else
        error('bad arg #1: expected "left", "right", or "down"; got ' .. tostring(direction), 2)
    end

    local edgeUnits = self:_getEdgeUnits(direction)

    local groundedDistance = 0

    for distance = 1, limit do
        local obstructed, grounded

        for _, v in ipairs(edgeUnits) do
            local r = v.row + (rowOffset * distance)
            local c = v.column + (columnOffset * distance)

            -- Check for obstruction
            if not obstructed and self.game:_getGridUnit(r, c) ~= false then
                obstructed = true
            end

            -- Check for ground under it
            -- TODO: This can be more efficient by running self:_getEdgeUnits() on the horizontal edge units to get the bottom ones out of those and only check those for groundedness
            if not grounded and self.game:_getGridUnit(r + 1, c) ~= false then
                grounded = true
            end
        end

        if obstructed then
            return (distance - 1), groundedDistance
        end

        if grounded then
            groundedDistance = groundedDistance + 1
        end
    end

    return limit, groundedDistance
end

-- Moves the piece by an offset, if the final location is unobstructed and within the grid. Returns success as a booleen.
function Piece:_move(dryRun, columnOffset, rowOffset, column, row, shape)
    local newColumn = (column or self.column) + (columnOffset or 0)
    local newRow = (row or self.row) + (rowOffset or 0)
    local newShape = shape or self.shape

    -- Return false if any unit of the piece is obstructed or out of bounds.
    for _, v in pairs(self:_getUnits(newColumn, newRow, newShape)) do
        if self.game:_getGridUnit(v.row, v.column) ~= false then
            return false
        end
    end

    if not dryRun then
        self.column, self.row, self.shape = newColumn, newRow, newShape
    end

    return true
end

-- Returns a booleen.
function Piece:_onGround()
    return self:_maxSingleDirectionMoveDistance("down", 1) == 0
end

-- Reset the lock timer, and add one lock action if on the ground
function Piece:_lockAction(count, skipGroundCheck)
    count = count or 1
    if (not skipGroundCheck) and self:_onGround() then
        self.lockActions = self.lockActions + count
    end
    self.lockTimer = 0
end

function Piece:_resetLock()
    self.lockActions = 0
    self.lockTimer   = 0
end

function Piece:_onLockButtonPress()
    self.lockButton = true
end

-- Returns whether the piece has fallen enough to move down
function Piece:_tickFallTimer(dt, fallRate)
    self.fallTimer = self.fallTimer + dt
    if fallRate and self.fallTimer >= fallRate then
        self.fallTimer = self.fallTimer - fallRate
        return true
    end
    return false
end

function Piece:_resetFallTimer()
    self.fallTimer = 0
end

-- TODO: Make fall timer an actual timer that counts down so this can be replaces with a simple = statement, removing the fallRate arg in the process
function Piece:setFallTimer(seconds, fallRate)
    self.fallTimer = fallRate - seconds
end

function Piece:_tickLockTimer(dt)
    self.lockTimer = self.lockTimer + dt
end



function Piece:_place()
    for _, v in pairs(self:_getUnits()) do
        if self.game:_getGridUnit(v.row, v.column) ~= nil then -- Don't write outside of the grid
            self.game.grid[v.row][v.column] = true
        end
    end
end



-- == LEVEL 2: Complex Behaviours ==

-- Returns success
-- TODO: return squish distance?
-- TODO: Optimize by only checking units when absolutely necessary (not running a full move every time--maybe check if each unit along the bottom is unblocked, seprately from the permanent block?)
-- TODO: Test dryRun and make sure it works
function Piece:squish(dryRun)
    local edgeUnits = self:_getEdgeUnits("down")
    local tryDistance = 1
    local blocked = {}
    while true do
        local allBlocked = true
        for k,v in pairs(edgeUnits) do
            if not blocked[k] then
                allBlocked = false

                local gridUnit = self.game:_getGridUnit(v.row + tryDistance, v.column)
                blocked[k] = gridUnit ~= false
            end
        end

        if allBlocked then
            return nil
        elseif self:_move(dryRun, 0, tryDistance) then
            return tryDistance
        end
        
        tryDistance = tryDistance + 1
    end
end

-- Returns success
-- Set shapeOffset to "flip" to change to the shape halfway across the shapes array (works with odd shape totals)
function Piece:rotate(shapeOffset)
    local shapesCount = #self.type.shapes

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
    local newShape = (self.shape + shapeOffset) % shapesCount
    if newShape == 0 then
        newShape = shapesCount
    end

    -- Try kick tables, return true if any kick works
    for _, offset in pairs(self.type:getKicks(self.shape, newShape)) do
        local upwardKick = offset.row < 0
        if ( (not upwardKick) or (self.upwardKicks < self.game.config.maxUpwardKicks) ) and
            self:_move(false, offset.column, offset.row, nil, nil, newShape) then
            self.upwardKicks = self.upwardKicks + (upwardKick and 1 or 0) -- Track upward kicks
            self:_lockAction()
            return true
        end
    end

    -- No kicks or every kick failed
    return false
end

-- TODO: This should handle the rotate debounce itself
function Piece:_rotateFromInputs(rotatePress, reverseRotatePress, flipRotatePress)
    if flipRotatePress or (rotatePress and reverseRotatePress) then
        self:rotate("flip")
    elseif rotatePress then
        self:rotate(1) -- Usually clockwise
    elseif reverseRotatePress then
        self:rotate(-1) -- Usually counter-clockwise
    end
end


-- Applies gravity if on the ground, otherwise increases the lock timer
-- TODO: Rename?
-- TODO: Move all of this an it's exclusive functions to it's own file, and have config passed as an argument
function Piece:_dropOrApplyGravityOrIncreaseLockTimer(dt, instantDrop, instantDropAndLock, softDrop)
    local config = self.game.config

    -- Debounce soft drop
    local softDropPress
    self.softDropDebounceTimer, softDropPress = debounce(self.softDropDebounceTimer, softDrop, dt, config.softDropRepeatRateSeconds, config.softDropRepeatDelaySeconds)


    if instantDropAndLock then
        local dropDistance = self:_maxSingleDirectionMoveDistance("down")
        self:_move(false, 0, dropDistance)
        self:_onLockButtonPress()

    -- TODO: Also this post-squish gravity cooldown needs to be reset, when? 
    elseif self:_onGround() then
        if softDropPress == "press" and self:squish() then
            self:_resetLock()
            self:setFallTimer(config.fallPostSquishDelaySeconds, self.game.config.fallRateSeconds) -- Post-squish gravity cooldown
            self.softDropDebounceTimer = config.softDropRepeatPostSquishDelaySeconds -- Manually set the delay until the next soft drop repeat
        -- TODO: Elseif for holding softdrop and (TODO) can squish that has a stopwatch of how long, then once it's past a (TODO) configured value do a squish and reset lock
            -- self:_resetLock()
            -- TODO: Add a little configurable cooldown for gravity after a squish 
        else
            -- TODO: Still on ground but squish was canceled, add squish timer to lock timer and reset squish timer
            self:_tickLockTimer(dt)
        end

    elseif softDropPress then
        self:_move(false, 0, 1)
        self:_resetFallTimer()
        self:_resetLock() -- TODO: Is this line needed?

    elseif instantDrop then
        -- TODO: Boilerplate?
        local dropDistance = self:_maxSingleDirectionMoveDistance("down")
        self:_move(false, 0, dropDistance)
        self:_resetLock()

    elseif self:_tickFallTimer(dt, self.game.config.fallRateSeconds) then
        -- Fall from gravity
        self:_move(false, 0, 1)
        self:_resetLock()
    end
end

function Piece:_placeIfLocked()
    if self:_isLocked() then
        self:_place()
        return true
    end
    return false
end

-- If the piece has moved further down than it has so far, reset the upward kick tracker
function Piece:_resetUpwardKicksIfLowestRowSoFar()
    if self.row > self.furthestRow then
        self.furthestRow = self.row
        self.upwardKicks = 0
    end
end



-- == LEVEL 1: Orchistrators ==
-- Does not own any data, only calls level 3 functions

-- Returns whether to delete the piece.
-- TODO: Instant gravity, see comment in CONFIG
-- TODO accept inpur table directly in all the functions here
-- TODO Run debounces all in one place (and just in Piece)
function Piece:_step(dt, inputs, rotatePress, reverseRotatePress, flipRotatePress)
    local config = self.game.config -- PLACEHOLDER for config being passed into the piece on creation

    -- TODO: flip rollback
    self:_rotateFromInputs(rotatePress, reverseRotatePress, flipRotatePress)
    self.horizontalMovement:step(inputs, config, dt)
    self:_dropOrApplyGravityOrIncreaseLockTimer(dt, inputs.instantDrop, inputs.lock, inputs.softDrop)

    if self:_placeIfLocked() then
        return true -- Delete the piece
    end

    self:_resetUpwardKicksIfLowestRowSoFar()

    return false -- Don't delete the piece
end



return Piece