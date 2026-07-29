local Piece = require("luafat.Piece.Piece")
local registry = require("luafat.registry")
local debounce = require("luafat.debounce")



-----------------
--  CONSTANTS  --
-----------------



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
    for h = 1, height, 1 do
        newGrid[h] = {}
        for w = 1, width, 1 do
            newGrid[h][w] = false
        end
    end
    return newGrid
end

-- Returns a NEW TABLE with all the keys of arg #1, with arg #2 values, with arg #1 values as a fallback
-- TODO: A more thorough was to determine whether an input is valid than just allowTypeMismatches. Maybe a list/range of allowed values, or maybe some sort of (metadata?) table of functions to test against?
-- TODO: Copy recursively?
-- WARNING: Is not recurvise; Will give direct access to the template's refrense pointers
local function defaultsTable(tbl, template, allowTypeMismatches)
    local output = {}

    if type(template) ~= "table" then
        error("bad arg #2: expected table, got " .. type(template), 2)
    elseif type(tbl) ~= "table" then
        -- Query a blank table instead of the input to functionally return a copy of the template
        tbl = {}

        --error("bad arg #1: expected table, got " .. type(tbl), 2)
    end

    for k, v in pairs(template) do
        if tbl[k] == nil then
            -- tbl doesn't have the key
            output[k] = v
        elseif (not allowTypeMismatches) and ( type(tbl[k]) ~= type(v) ) then
            -- type mismatch
            output[k] = v
        else
            -- tbl has the key
            output[k] = tbl[k]
        end
    end

    return output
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
        newPieceCooldown = 0, -- PLACEHOLDER for a proper warm-up between pieces, so pressing lock doesnt immeadiately place like ten pieces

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
        fallRateSeconds = 2, -- Positive number above 0, or false to disable gravity (TODO), or true for instant gravity (TODO)
        moveRepeatDelaySeconds = 0.2, -- How long a direction needs to be held until it starts repeating the movement. False to skip the initial delay
        moveRepeatRateSeconds = 0.075, -- How often to move when a driection is held down. False to disable subsequent repeats after initial repeat.
        moveRepeatDistance = 1, -- Distance in units to move the piece on a repeat

        softDropRepeatDelaySeconds = 0.2,
        softDropRepeatRateSeconds = 0.075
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

-- TODO Put in it's own contants section
local inputDefaults = {
    left = false,
    right = false,
    rotate = false,
    rotateReverse = false,
    rotateFlip = false,
    softDrop = false,
    instantDrop = false,
    lock = false
}

-- WIP
function GameState:step(dt, inputs)
    local private = registry[self]

    -- TODO: Parameters need to be far stricter in what's accepted to prevent errors
    dt = dt or 0.0167 -- About ~59.9/sec
    inputs = defaultsTable(inputs, inputDefaults)

    -- Get a new piece if there isn't one already
    -- TODO: Make piece a subclass of a new GameElement class, and have all GameElements have a step funtion and be in one table under GameState private
    -- TODO: private.newPieceCooldown is just a placeholder for new piece objects having a warm-up period; usually a new piece should be created as soon as a step starts without one 
    if not private.currentPiece then
        if private.newPieceCooldown > 0 then
            private.newPieceCooldown = private.newPieceCooldown - dt
        else
            -- PLACEHOLDER for bag logic
            private.currentPiece = Piece.new(private, private.pieceType)
    
            -- PLACEHOLDER game over logic
            -- TODO: Dont run that function from this script…!
            if not private.currentPiece:_move() then
                error("Game over!")
            end

            private.newPieceCooldown = 0.5
        end
    end

    -- Rotation Key Debounce
    -- TODO: This will probably need to be handled by the piece, since it'll need to know how long each was pressed for if it's gonna get rollbacks
    local rotatePress, reverseRotatePress, flipRotatePress
    self.rotateDebounce, rotatePress = debounce(self.rotateDebounce, inputs.rotate)
    self.reverseRotateDebounce, reverseRotatePress = debounce(self.reverseRotateDebounce, inputs.rotateReverse)
    self.flipRotateDebounce, flipRotatePress = debounce(self.flipRotateDebounce, inputs.rotateFlip)

    -- Step the piece, if it exists
    if private.currentPiece and private.currentPiece:_step(dt, inputs.left, inputs.right, rotatePress, reverseRotatePress, flipRotatePress, inputs.instantDrop, inputs.lock, inputs.softDrop) then -- TODO: Make step take the inputs table directly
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

            private:runRowClearCallbacks()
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