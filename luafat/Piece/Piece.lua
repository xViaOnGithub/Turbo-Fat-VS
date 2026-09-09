-- TODO Just get rid of the levels thing...

local registry = require("luafat.registry")
local pulse = require("luafat.pulse")

local horizontalMovement = require("luafat.Piece.horizontal_movement")
local verticalMovement = require("luafat.Piece.vertical_movement")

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


--------------
-- CONSANTS --
--------------

-- TODO: Add to config
local SPAWN_COLUMN = 4
local SPAWN_ROW = 4
-- local PRE_SPAWN_DURATION_SECONDS = 
local PRE_SPAWN_SKIP_DELAY_FROM_HOLDING_LOCK_SECONDS = 0.5 -- How long lock must be held from a piece spawning to hard drop it without letting go of lock first. Set higher than PRE_SPAWN_DURATION_SECONDS to disable this behavior. In Turbo Fat, this value depends on the level speed

-- TODO: Make this configurable...? Or maybe it should be determined by a function that uses grid size
-- TODO: Once this is (a) configurable (function), there should also be an way to choose whether to use these spawn tables from Turbo Fat, or used move forgiving combined spawn tables. THIS MIGHT BE OUTSIDE THE SCOPE OF THE MODULE. 
local SPAWN_TABLES = {
    center = {
        {column = 0,  row = 0 },
        {column = 0,  row = -1},

        {column = -1, row = 0 },
        {column = -1, row = -1},

        {column = 1,  row = 0 },
        {column = 1,  row = -1}
    },
    left = {
        {column = -4, row = 0 },
        {column = -4, row = -1},

        {column = -3, row = 0 },
        {column = -3, row = -1},

        {column = -2, row = 0 },
        {column = -2, row = -1},

        {column = -1, row = 0 },
        {column = -1, row = -1},

        {column = 0,  row = 0 },
        {column = 0,  row = -1},

        {column = 1,  row = 0 },
        {column = 1,  row = -1}
    },
    right = {
        {column = 4,  row = 0 },
        {column = 4,  row = -1},

        {column = 3,  row = 0 },
        {column = 3,  row = -1},

        {column = 2,  row = 0 },
        {column = 2,  row = -1},

        {column = 1,  row = 0 },
        {column = 1,  row = -1},

        {column = 0,  row = 0 },
        {column = 0,  row = -1},

        {column = -1, row = 0 },
        {column = -1, row = -1}
    }
}

-----------------------
--                   --
-----------------------


local Piece = {}
Piece.__index = Piece


function Piece.new(gameStatePrivate, pieceType)
    local self = setmetatable({
            -- TODO: Do these have a level? If so, it should be 3.
            shape       = 1,
            row         = SPAWN_ROW,
            column      = SPAWN_COLUMN,

            -- == LEVEL 3: BASIC ACTIONS ==
            lockButton = false,


            -- -- debug
            -- lockActions = 99999999,
            -- lockTimer = 99999999,

            -- == LEVEL 2 ==
            -- Piece:_resetUpwardKicksIfLowestRowSoFar()
            furthestRow  = 0, -- The highest row number (lowest on the board) the piece has ended a step on. upwardKicks is reset whenever it increases.

            -- TODO: What level is this ACTUALLY?
            upwardKicks  = 0, -- Counts up every time a successful rotation kick moves the piece upwards. Reset when the piece moves further down than it has before. TODO: Should the (control of the) varible itself be level 3?

            -- Pointers
            game = gameStatePrivate, -- Pointer to the GameState that created it
            ["type"] = registry[pieceType], -- Private data of it's PieceType

            -- Pre-Spawn
            spawnWarmup = 1, -- TODO: Make this configurable, give better name that indicate it's a timer
            preSpawnSkipDebounceLock = false,

            firstStepTaken = false
        }, Piece)

    self.horizontalMovement = horizontalMovement.new(self)
    self.verticalMovement = verticalMovement.new(self)

    -- Initializes self.lockTimer, self lockActions
    self:_resetLock()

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
    return self.lockButton or self.lockTimer <= 0 or self.lockActions >= self.game.config.lockActions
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

-- Reset the lock timer, and add one lock action
function Piece:_lockAction(count)
    self.lockActions = self.lockActions + (count or 1)
    self.lockTimer = self.game.config.lockTimerSeconds
end

function Piece:_resetLock()
    self.lockActions = 0
    self.lockTimer   = self.game.config.lockTimerSeconds
end

function Piece:manualLock()
    self.lockButton = true
end

function Piece:_tickLockTimer(dt)
    self.lockTimer = self.lockTimer - dt
end

-- TODO: DO NOT WRITE DIRECTLY TO THE GRID, MAKE AN EXTERNAL FUNCTION FOR THAT
function Piece:_place()
    local group = {
        flavors = {self.type.flavor}
    }

    for _, v in pairs(self:_getUnits()) do
        if self.game:_getGridUnit(v.row, v.column) ~= nil then -- Don't write outside of the grid
            self.game.grid[v.row][v.column] = group
        end
    end

    -- TODO: Use a GameState function to set this instead of modifying GameState directly
    table.insert(self.game.gridPieces, group)
end



-- == LEVEL 2: Complex Behaviours ==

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
            if self:_onGround() then
                self:_lockAction()
            end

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

    -- Set a local flag if this is the first step
    local firstStep = not self.firstStepTaken
    self.firstStepTaken = true

    -- TODO: Have configs that can make this work identially to Turbo Fat, including charging up initial DAS, 
    if self.spawnWarmup > 0 then
        self.spawnWarmup = self.spawnWarmup - dt

        

        -- Set shape from inputs
        -- DEBT: This assumes the piece has 4 total states
        if inputs.rotateFlip or (inputs.rotate and inputs.rotateReverse) then
            self.shape = 3
        elseif inputs.rotate then
            self.shape = 2
        elseif inputs.rotateReverse then
            self.shape = 4
        else
            self.shape = 1
        end

        -- Pick spawn table from inputs
        local spawnTable
        if inputs.left and not inputs.right then
            spawnTable = SPAWN_TABLES.left
        elseif inputs.right and not inputs.left then
            spawnTable = SPAWN_TABLES.right
        else
            spawnTable = SPAWN_TABLES.center
        end

        -- Test each spawn table
        -- FIXME: Piece will stay where it is if the current position is unobstructed and all positions of the spawn table are obstructed. Expected behaviour: piece always goes somewhere on spawn table, and is forced into final offset of spawn table of none are provided.
        for k,v in pairs(spawnTable) do
            if self:_move(false, v.column, v.row, SPAWN_COLUMN, SPAWN_ROW) then
                break
            end
        end
        -- TODO: Should anything be done if piece doesn't fit after spawn tables?

        -- TODO: Also include soft drop and instant drop to cancel it
        -- If a drop button is down, set the timer to 0 and move on to regular movement. Otherwise stop here
        local skipFromLock
        self.preSpawnSkipDebounceLock, skipFromLock = pulse(self.preSpawnSkipDebounceLock, inputs.lock, dt, PRE_SPAWN_SKIP_DELAY_FROM_HOLDING_LOCK_SECONDS)

        if skipFromLock and not (firstStep and skipFromLock == "start") then
            self.spawnWarmup = 0
        else
            -- Skip the rest of the piece's logic
            return false -- Don't delete piece
        end
    end

    -- Game over from top-out if the piece is obstructed at the begining of the step
    -- TODO: Should this only be done once after the spawn warmup ends? If so, what should be done if it happens after spawning?
    if not self:_move(true) then
        error("Piece spawning blocked; Game over!") -- TODO: Move Game Over logic back to GameState as a return code
    end

    -- TODO: Make a config that makes manual lock freeze the piece but keeps ticking the lock timer, and can be fully locked by pressing lock again (or maybe holding it?), or cancelled by soft dropping (which needs to not squish immeadiately)

    -- TODO: flip rollback
    -- TODO: Split this off into it's own script
    self:_rotateFromInputs(rotatePress, reverseRotatePress, flipRotatePress)

    local lockActionsFromHz = self.horizontalMovement:step(inputs, config, dt)
    if lockActionsFromHz then
        self:_lockAction(lockActionsFromHz) -- TODO: remove ground check from this lock function
    end

    -- TODO: lockInstruction needs a better name
    local lockInstruction = self.verticalMovement:step(inputs, config, dt)
    if lockInstruction == "tick" then
        self:_tickLockTimer(dt)
    elseif lockInstruction == "reset" then
        self:_resetLock()
    elseif lockInstruction == "manual" then
        self:manualLock()
    end

    -- TODO: Lock updating here, seprately from the logic functions above

    if self:_isLocked() then
        self:_place()
        return true -- Delete the piece
    end

    self:_resetUpwardKicksIfLowestRowSoFar()

    return false -- Don't delete the piece
end



return Piece