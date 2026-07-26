local Piece = require("luafat.Piece")
local registry = require("luafat.registry")
local debounce = require("luafat.debounce")


------------------------
--  HELPER FUNCTIONS  --
------------------------

--[[
-- DEBUG
local function printTableToError(tbl)
    local entries = {}
    for k, v in pairs(tbl) do
        table.insert(entries, tostring(k) .. " = " .. tostring(v))
    end
    error("\n" .. table.concat(entries, "\n"), 2)
end
--]]

local function generateGrid(width, height)
    local newGrid = {}
    for h in 1, height, 1 do
        newGrid[h] = {}
        for w in 1, width, 1 do
            newGrid[h][w] = false
        end
    end
    return newGrid
end

---------------
--  PRIVATE  --
---------------

local Private = {}
Private.__index = Private


-- TODO: Clean this up
function Private.new(public, pieceType)
    local self = {
        public = public,

        currentPiece = nil, -- TODO: Replace with a table that can hold game elements like pieces and non-piece entities
        pieceType = pieceType, -- PLACEHOLDER for a bag system, also needs defaults!

        -- Input debounces
        rotateDebounce        = false,
        reverseRotateDebounce = false,
        flipRotateDebounce    = false,

        -- Callbacks
        rowClearCallbacks = {}
    }

    -- TODO: Make some different registries that can store speeds and stuff
    -- TODO: A function for defaults that can check for a type() match and applies the default, if it's nil or the wrong type. And it needs to treat false as a valid entry, if booleens are allowed
    -- TODO: store these magic number defaults somewhere
    self.config = {
        maxUpwardKicks = 3, -- 3, whole number

        -- Locking
        lockDelaySeconds = 2, -- 
        maxLockActions = 15, -- 15 is the standard for Turbo Fat and that other game (https://github.com/Poobslag/turbofat/blob/b34a1dc14322d80b07aed0dc6d3042e24385ea73/project/src/main/puzzlez/piece/piece-speeds.gd#L14)

        -- Speed
        fallRateSeconds = 0.8, -- Positive number above 0, or false to disable gravity (TODO), or true for instant gravity (TODO)
        moveRepeatDelaySeconds = 0.3, -- How long a direction needs to be held until it starts repeating the movement. False to skip the initial delay
        moveRepeatRateSeconds = 0.1, -- How often to move when a driection is held down. False to disable subsequent repeats after initial repeat.
        moveRepeatDistance = 1, -- Distance in units to move the piece on a repeat
    }

    self.grid = generateGrid(9, 20) -- TODO: Make grid configurable

    setmetatable(self, Private)
    return self
end

-- Returns nil if the slot doesn't exist. Otherwise, returns grid units data.
-- Called by Piece, and when clearing lines
function Private:_getGridUnit(row, column)
    if self.grid[row] then
        return self.grid[row][column]
    else
        return nil
    end
end

-- == Running callbacks == --

-- TODO: Pass the index of the row into it
function Private:runRowClearCallbacks()
    for _, v in pairs(self.rowClearCallbacks) do
        v()
    end
end



--------------
--  PUBLIC  --
--------------

local GameState = {}
GameState.__index = GameState


function GameState.new(pieceType)
    local self = {}
    setmetatable(self, GameState)
    registry[self] = Private.new(self, pieceType)
    return self
end


-- == CALLBACKS ==

function GameState:onRowClear(functionToRun)
    local private = registry[self]
    if type(functionToRun) == "function" then
        table.insert(private.rowClearCallbacks, functionToRun)
    else
        error( "Expected function, got " .. type(functionToRun) )
    end
end





-- ==


-- WIP
-- TODO: Use a table for controls, and add a metatable that points to fallbacks
function GameState:step(dt, leftButton, rightButton, rotateButton, reverseRotateButton, flipRotateButton)
    local private = registry[self]

    -- TODO: Parameters need to be far stricter in what's accepted to prevent errors
    -- Parameter Defaults
    dt           = dt or 0.0167 -- About ~59.9/sec
    leftButton   = leftButton or false
    rightButton  = rightButton or false
    rotateButton = rotateButton or false
    reverseRotateButton = reverseRotateButton or false
    flipRotateButton = flipRotateButton or false


    -- Get a new piece if there isn't one already
    -- TODO: Rename it to just self.piece
    if not private.currentPiece then
        -- PLACEHOLDER for bag logic
        private.currentPiece = Piece.new(private, private.pieceType)

        -- PLACEHOLDER game over logic
        -- TODO: Dont run that function from this script…!
        if not private.currentPiece:_move() then
            error("Game over!")
        end
    end

    -- Rotation Key Debounce
    -- TODO: This will probably need to be handled by the piece, since it'll need to know how long each was pressed for if it's gonna get rollbacks
    local rotatePress, reverseRotatePress, flipRotatePress
    self.rotateDebounce, rotatePress = debounce(self.rotateDebounce, rotateButton)
    self.reverseRotateDebounce, reverseRotatePress = debounce(self.reverseRotateDebounce, reverseRotateButton)
    self.flipRotateDebounce, flipRotatePress = debounce(self.flipRotateDebounce, flipRotateButton)

    -- Step the piece
    if private.currentPiece:_step(dt, leftButton, rightButton, rotatePress, reverseRotatePress, flipRotatePress) then
        private.currentPiece = nil
    end


    -- WIP: Clear empty rows
    for rowIndex, rowValue in pairs(private.grid) do
        local rowIsFull = true
        for _, unit in pairs(rowValue) do
            -- Should this use self:_getGridUnit()?
            if not unit then
                rowIsFull = false
                break
            end
        end
        if rowIsFull then
            -- Delete this row and insert a new row at the top
            table.remove(private.grid, rowIndex)
            table.insert(private.grid, 1, { false, false, false, false, false, false, false, false, false }) -- TODO Move the new row template somewhere, OR replace this with something that keeps the grid's shape intact

            private:_runRowClearCallbacks()
        end
    end
end

-- PLACEHOLDER solution for rendering
-- TODO: Maybe pass some of these as return values
-- TODO: DO NOT EXPOSE PRIVATE TABLES
-- TODO: This should be rewritten anyways to give what is needed for rendering and nothing else
function GameState:getGridAndPiece()
    local private = registry[self]

    if private.currentPiece then
        return private.grid, private.currentPiece:_getUnits(), 1 - (private.currentPiece.lockTimer / private.config.lockDelaySeconds)
    else
        return private.grid, {}, 0
    end
end




return GameState