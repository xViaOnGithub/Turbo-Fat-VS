-- TODO Just get rid of the levels thing...

local registry = require("luafat.registry")
local debounce = require("luafat.debounce")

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
        fallTimer = 0, -- Counts up

        -- Piece:_horizontalMovement()
        moveBufferColumns = 0, -- TODO: Maybe could use a better name?

        -- Piece:_getMoveColumnsFromInputs()
        leftMoveButtonElapsed           = 0,
        rightMoveButtonElapsed          = 0,
        lastHorizontalMovementDirection = false,
        horizontalMovementDebounce      = false,

        -- == LEVEL 2 ==
        -- Piece:_resetUpwardKicksIfLowestRowSoFar()
        furthestRow  = 0, -- The highest row number (lowest on the board) the piece has ended a step on. upwardKicks is reset whenever it increases.

        -- TODO: What level is this ACTUALLY?
        upwardKicks  = 0 -- Counts up every time a successful rotation kick moves the piece upwards. Reset when the piece moves further down than it has before. TODO: Should the (control of the) varible itself be level 3?
    }

    -- Pointers
    self.game = gameStatePrivate                          -- Pointer to the GameState that created it
    self.type = registry[pieceType]                -- Private data of it's PieceType
    self.kickTable = registry[self.type.kickTable] -- Private data of it's PieceType's kick table

    self.softDropButtonElapsed = 0

    setmetatable(self, Piece)
    return self
end


-- TODO: each level should have its own separate variables (level 4 should have none), and should only call the functions in the same level or previous level


-- == GETTERS & QUERIES ==
-- Doesn't have/change any data of it's own, can be used by 2 and 3

-- Returns an array with a table for each unit of the piece, each with two keys: column, and row
function Piece:_getUnits(column, row, shape)
    local output = {}

    -- Default to the piece's current position
    column       = column or self.column
    row          = row or self.row
    shape        = shape or self.shape

    for unitRow, rowUnits in pairs(self.type.shapes[shape]) do
        for unitColumn, _ in pairs(rowUnits) do
            table.insert(output, {
                column = column + (unitColumn - 1),
                row    = row + (unitRow - 1)
            })
        end
    end
    return output
end

-- Direction is "down", "left", or "right"
-- Assumes higher row indexes are down, and higher column indexes are right
-- Direction is "down", "left", or "right"
-- TODO: Can be further optimized by tracking the size of overhangs to skip certain units after the piece has moved far enough that the overhang has make it to a grid unit that another piece unit occupied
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
            if not grounded or self.game:_getGridUnit(r + 1, c) ~= false then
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
-- TODO: Isn't
function Piece:_onGround()
    -- TODO: Replace with the optimized single direction move function (TODO) moving one unit downwards
    return not self:_move(true, 0, 1)
end

-- Reset the lock timer, and add one lock action if on the ground
function Piece:_lockAction(count, skipGroundCheck)
    count = count or 1
    if skipGroundCheck or self:_onGround() then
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

function Piece:_tickLockTimer(dt)
    self.lockTimer = self.lockTimer + dt
end

-- TODO: Make config passed through parameters instead of reading it directly
-- TODO: both this function and it's variables need better names
-- Returns two values: how many (more) columns to add to the move buffer, and whether you should to clear the move buffer before adding them.
-- Meant to run every piece step.
function Piece:_getMoveColumnsFromInputs(left, right, dt)
    local direction


    if left then
        self.leftMoveButtonElapsed = self.leftMoveButtonElapsed + dt
    else
        self.leftMoveButtonElapsed = 0
    end

    if right then
        self.rightMoveButtonElapsed = self.rightMoveButtonElapsed + dt
    else
        self.rightMoveButtonElapsed = 0
    end


    if left and right then
        -- Use the direction that has been held for longer. Use left if they are equal.
        if self.leftMoveButtonElapsed <= self.rightMoveButtonElapsed then
            direction = -1
        else
            direction = 1
        end
    elseif left then
        direction = -1
    elseif right then
        direction = 1
    else
        direction = false
    end


    local lastDirection = self.lastHorizontalMovementDirection
    self.lastHorizontalMovementDirection = direction -- For next time this function is ran

    if not direction then
        self.horizontalMovementDebounce = false
        return 0, true -- Set to 0 columns
    end


    if direction ~= lastDirection then
        -- Clear the debounce, so this will be considered a fresh press even if directions just switched but piece is still moving
        self.horizontalMovementDebounce = false
    end


    local config = self.game.config

    local pressType
    self.horizontalMovementDebounce, pressType = debounce(self.horizontalMovementDebounce, direction, dt, config.moveRepeatRateSeconds, config.moveRepeatDelaySeconds)

    if pressType == "press" then
        return direction, true -- Set to one column in the new direction
    elseif pressType == "repeat" then
        return config.moveRepeatDistance * direction, false -- Add columns in direction based on config
    else
        return 0, false -- Don't change the count (add 0 columns)
    end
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
-- Set shapeOffset to "flip" to change to the shape halfway across the shapes array (works with odd shape totals)
function Piece:_rotate(shapeOffset)
    local shapesCount = #self.type.shapes

    if shapeOffset == "flip" then
        local half = shapesCount / 2

        if shapesCount % 2 == 0 then
            shapeOffset = shapesCount / 2
        else
            if self.shape > half then
                shapeOffset = math.ceil(half)
            else
                shapeOffset = math.floor(half)
            end
        end
    end

    -- Wrap around the shapes array if the new shape is below 1 or higher than the total amount of shapes
    local newShape = (self.shape + shapeOffset) % shapesCount

    if newShape == 0 then
        newShape = shapesCount
    end

    -- Try rotate the piece to it's next shape in place, return true if that works
    if self:_move(false, 0, 0, nil, nil, newShape) then
        self:_lockAction()
        return true
    end

    -- Try kick tables, return true if any kick works
    if self.kickTable then
        for _, v in pairs(self.kickTable) do
            local shapesMatch, inverted

            -- Check all the valid shape transitions until it finds one that matches, then set a flag
            for _, v2 in pairs(v.shapes) do
                if (v2.before == self.shape) and (v2.after == newShape) then
                    shapesMatch = true
                    break
                elseif v2.reversible and (v2.before == newShape) and (v2.after == self.shape) then -- If the "reversible" flag is set within, the before and after can be swapped, which will flip the signs of the offsets.
                    shapesMatch = true
                    inverted    = true
                    break
                end
            end

            -- If the flag was set, attempt to move with every offset in the array, return if any work.
            if shapesMatch then
                for _, v2 in pairs(v.offsets) do
                    local rowOffset = v2.row or 0
                    local columnOffset = v2.column or 0

                    if inverted then
                        rowOffset = rowOffset * -1
                        columnOffset = columnOffset * -1
                    end

                    -- Set flags if the kick moves the piece upward, and if the upward kick limit was hit
                    local kickIsUpward, cancel
                    if rowOffset < 0 then
                        kickIsUpward = true
                        if self.upwardKicks >= self.game.config.maxUpwardKicks then
                            -- Skip this kick
                            cancel = true
                        end
                    end

                    if (not cancel) and self:_move(false, columnOffset, rowOffset, nil, nil, newShape) then
                        -- If the piece was moved up, increment the upward kick counter
                        if kickIsUpward then
                            self.upwardKicks = self.upwardKicks + 1
                        end

                        self:_lockAction()
                        return true
                    end
                end
            end
        end
    end

    -- Every kick availible (if any) has failed
    return false
end

-- TODO: This should handle the rotate debounce itself
function Piece:_rotateFromInputs(rotatePress, reverseRotatePress, flipRotatePress)
    if flipRotatePress or (rotatePress and reverseRotatePress) then
        self:_rotate("flip")
    elseif rotatePress then
        self:_rotate(1) -- Usually clockwise
    elseif reverseRotatePress then
        self:_rotate(-1) -- Usually counter-clockwise
    end
end

function Piece:_horizontalMovement(left, right, dt)
    local newColumns, resetMoveBufferColumns = self:_getMoveColumnsFromInputs(left, right, dt)
    if resetMoveBufferColumns then
        self.moveBufferColumns = newColumns
    else
        self.moveBufferColumns = self.moveBufferColumns + newColumns
    end

    if self.moveBufferColumns ~= 0 then
        -- PLACEHOLDER/TODO: make an optimized function that only works in one direction tests, how far the block can go in one direction with its parameter as the limit. it should return how far it can go.
        local direction, sign

        if self.moveBufferColumns > 0 then
            direction = "right"
            sign = 1
        else
            direction = "left"
            sign = -1
        end

        -- TODO CHANGE THAT FUNCTION TO HAVE A BOOLING, INSTEAD OF A STRING AND A BOOLING, IS WHETHER IT IS HORIZONTAL OR VERTICAL. THEN, HAVE IT RETURN SIGNED INTEGER
        local distance, groundedDistance = self:_maxSingleDirectionMoveDistance(direction, math.abs(self.moveBufferColumns))

        if distance > 0 then
            self:_move(false, distance * sign)
            self.moveBufferColumns = self.moveBufferColumns - (distance * sign)

            -- Count one lock action for each unit moved along the ground
            self:_lockAction(groundedDistance,  true)
        end
    end
end

-- Applies gravity if on the ground, otherwise increases the lock timer
-- TODO: Rename?
function Piece:_dropOrApplyGravityOrIncreaseLockTimer(dt, instantDrop, instantDropAndLock, softDrop)
    local config = self.game.config

    -- Debounce soft drop
    local softDropPress
    self.softDropButtonElapsed, softDropPress = debounce(self.softDropButtonElapsed, softDrop, dt, config.softDropRepeatRateSeconds, config.softDropRepeatDelaySeconds)


    if instantDropAndLock then
        local dropDistance = self:_maxSingleDirectionMoveDistance("down")
        self:_move(false, 0, dropDistance)
        self:_onLockButtonPress()

    elseif self:_onGround() then
        self:_tickLockTimer(dt)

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
-- TODO accept inpur table directly
-- TODO Run debounces all in one place (and just in Piece)
function Piece:_step(dt, left, right, rotatePress, reverseRotatePress, flipRotatePress, instantDrop, lock, softDrop)
    -- TODO: flip rollback
    self:_rotateFromInputs(rotatePress, reverseRotatePress, flipRotatePress)
    self:_horizontalMovement(left, right, dt)
    self:_dropOrApplyGravityOrIncreaseLockTimer(dt, instantDrop, lock, softDrop)

    if self:_placeIfLocked() then
        return true -- Delete the piece
    end

    self:_resetUpwardKicksIfLowestRowSoFar()

    return false -- Don't delete the piece
end



return Piece