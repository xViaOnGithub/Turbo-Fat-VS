-- GameState objects will be exposed outside of the module. 

local public = require("luafat.src.utils.public") -- TODO: Needs a better name or to change for it works
local pulse = require("luafat.src.utils.pulse")

local ActivePiece = require("luafat.src.GameState.ActivePiece.init")
local Playfield = require("luafat.src.GameState.Playfield.init")

-----------------
--  CONSTANTS  --
-----------------

local INPUTS_TEMPLATE = {
    left = false,
    right = false,
    rotate = false,
    rotateReverse = false,
    rotateFlip = false,
    softDrop = false,
    instantDrop = false,
    lock = false
}

-- TODO: Makea sort of object for this (or maybe just for some of these?) called a SpeedRule that can be passed into a GameState by external scripts to change the speed mid-game
-- TODO: Should Piece be reading config directly from it's parent GameState like it is right now...?
-- TODO: Decide on defualt values, and tweak the test game instead of the default values when debugging
local CONFIG_TEMPLATE = {
    maxUpwardKicks = 3, -- Must be whole number
    rotateFlipComboWindowSeconds = 0.12, -- How long the player has to flip the piece by pressing rotate and rotate reverse at the same time. Number above zero, ~0.1166 in Turbo Fat
    comboDurationPlacedPieces = 2, -- How many pieces can be placed without clearing a line of making a box before a combo is broken 

    -- Locking
    lockTimerSeconds = 1, -- number
    lockActions = 15, -- Turbo Fat tweaks this based on level speed, and 15 is the standard for that other game

    -- Speed
    fallRateSeconds = 1, -- Positive number above 0, or false to disable gravity (TODO), or true for instant gravity (TODO)
    fallPostSquishDelaySeconds = 1.5,
    moveRepeatDelaySeconds = 0.35, -- How long a direction needs to be held until it starts repeating the movement. False to skip the initial delay
    moveRepeatRateSeconds = 0.04, -- How often to move when a driection is held down. False to disable subsequent repeats after initial repeat.
    moveRepeatDistance = 1, -- Distance in units to move the piece on a repeat
    softDropRepeatDelaySeconds = 0.35,
    softDropRepeatRateSeconds = 0.04,
    softDropRepeatPostSquishDelaySeconds = 0.35,
    preSpawnDurationSeconds = 1 -- Number, at least 0 (0 would run pre-spawn movement once and then immeadiately begin regular movement)
}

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


--[[
-- Returns a number
-- TODO: Should this go to a utils script?
local function getTableLength(t)
    if type(t) ~= "table" then
        error("bad arg #1: expected table, got " .. type(t), 2)
    end

    local count = 0
    local k = next(t)
    while k ~= nil do
        count = count + 1
        k = next(t, k)
    end

    return count
end
--]]

--------------
--  PUBLIC  --
--------------

local PublicGameState = {}
PublicGameState.__index = PublicGameState


-- == CALLBACKS ==

-- The function entered should have two args, first is set to the row index, second is set to a function that can be used in a for loop to iterate (and count!) each cell to get it's CellGroup's public table
-- Example: Public:onRowClear(function(row, eachRowCell) ... end)
function PublicGameState:onRowClear(functionToRun)
    local private = public.getPrivate(self)

    -- Make sure a function was given
    if type(functionToRun) == "function" then
        private.newRowClearCallback(functionToRun)
    else
        error( "Expected function, got " .. type(functionToRun), 2)
    end
end


-- Example: Public:onTopOut(function() ... end)
function PublicGameState:onTopOut(functionToRun)
    local private = public.getPrivate(self)

    -- Make sure a function was given
    if type(functionToRun) == "function" then
        private.newTopOutCallback(functionToRun)
    else
        error( "Expected function, got " .. type(functionToRun), 2)
    end
end


-- ==

function PublicGameState:step(dt, inputs)
    local private = public.getPrivate(self)
    private:step(dt, inputs)
end


-- For rendering
-- TODO: Needs better name
-- TODO: Should the logic of this be moved to the private GameState...?
function PublicGameState:getActivePiece()
    local private = public.getPrivate(self)
    local piece = private.activePiece

    if piece then
        return true, piece:getDataForRendering(private.config)
    else
        return false
    end
end

-- Use in a for loop
-- Index, piece type, what # piece it is, what # bag it is
-- TODO: Should the logic of this be moved to the private GameState...?
function PublicGameState:eachBagItem()
    local private = public.getPrivate(self)
    local bag = private.bag
    local i = 0
    return function()
        i = i + 1
        if i <= #bag then
            local bagEntry = bag[i]

            return i, bagEntry.pieceType.public, bagEntry.pieceCounter, bagEntry.bagCounter
        end
    end
end

-- For use in for loop
-- TODO: Return CellGroup's public tables
-- A wrapper for Playfield:eachCell() that is safe to expose outside the module
-- Returns column, row, is empty?, is garbage?, flavors (array), up neighbor, down neighbor, left neighbor, right neighbor
function PublicGameState:eachPlayfieldCell()
    local private = public.getPrivate(self)
    local playfield = private.playfield

    local nextCell = playfield:eachCell(true)

    return function() -- TODO: With some adjustments, this can probably just return a modified playfield:eachCell(true)
        local column, row, cell, up, down, left, right = nextCell()

        local cellPublic = cell and cell.public

        return column, row, cellPublic, up, down, left, right
    end
end

function PublicGameState:getCombo()
    local private = public.getPrivate(self)
    return private.combo, private.comboMovesLeft
end

-----------------
--  GameState  --
-----------------

local GameState = {}
GameState.__index = GameState


-- TODO: Clean this up

-- No good very bad PLACEHOLDER function
-- TODO: Clean this up and make it data-driven
function GameState:placeholderNewBag()
    local bag = self.bag or {}
    local types = {
        self.pieceTypes.T,
        self.pieceTypes.U,
        self.pieceTypes.O,
        self.pieceTypes.V,
        self.pieceTypes.J,
        self.pieceTypes.P,
        self.pieceTypes.L,
        self.pieceTypes.Q
    }

    -- Duplicate a random key
    local extra = types[math.random(8)]

    -- Reroll once if that key was "O"
    if extra == self.pieceTypes.O then
        extra = types[math.random(8)]
    end

    -- Add that random key to the lists
    table.insert(types, extra)

    self.bagCounter = (self.bagCounter or 0) + 1

    -- Add references to the cooresponding PieceTypes to the bag in a random order
    for i = 9, 1, -1 do
        local key = math.random(i) -- TODO: Save to use as the next seed, and save final seed between function calls, and allow setting initial seed? only if seed algorithym is consistant across platforms tho

        self.bagEntryCounter = (self.bagEntryCounter or 0) + 1

        table.insert(bag, {
                pieceType = types[key],
                pieceCounter = self.bagEntryCounter,
                bagCounter = self.bagCounter
            })
        table.remove(types, key)
    end

    self.bag = bag
end


function GameState.new(pieceTypes, config)
    local self = {
        activePiece = nil, -- TODO: Replace with a table that can hold game elements like pieces and non-piece entities
        pieceTypes = pieceTypes, -- PLACEHOLDER holds piecetypes of certain keys, all others will be ignored for now

        -- Input debounces
        rotateDebounce        = false,
        reverseRotateDebounce = false,
        flipRotateDebounce    = false,

        -- Callbacks
        rowClearCallbacks = {},
        topOutCallbacks = {},

        combo = 0,
        comboMovesLeft = 0, -- Set to comboDurationPlacedPieces when a combo starts or is extended

        toppedOut = false -- Set when a piece is obstructed when it spawns, to run a callback and make room at the begining of the next step
    }
    
    self.config = defaultsTable(config, CONFIG_TEMPLATE)
    
    self.playfield = Playfield.new(self)

    setmetatable(self, GameState)
    
    -- Make a public table for this object to expose
    self.public = public.createPublic(self, PublicGameState)

    self:placeholderNewBag() -- Ran after the metatable is set, creates self.bag and self.bagEntryCounter

    return self
end


-- == Callbacks == -- TODO Move to it's own script

function GameState:newRowClearCallback(functionToRun)
    table.insert(self.rowClearCallbacks, functionToRun)
end

-- TODO: Instead of cleared row indexes, what if this was ran when the row is about to be removed, and returning true cancels it
-- ONLY FOR USE FROM Playfield
-- WIP
-- Runs once per row
function GameState:runRowClearCallbacks(rowIndex, rowCellIterator)
    for _, v in ipairs(self.rowClearCallbacks) do
        v(rowIndex, rowCellIterator)
    end
end

------------------------------

function GameState:newTopOutCallback(functionToRun)
    table.insert(self.topOutCallbacks, functionToRun)
end

function GameState:runTopOutCallbacks()
    for _, v in ipairs(self.topOutCallbacks) do
        v()
    end
end

------------------------------


-- TODO Make customizable?
-- DEBT super unoptinized
-- TODO Return success? Return info on box created?
-- Returns success
function GameState:boxAtPosition(pieceCellCountGrid, column, row, width, height)
    local playfield = self.playfield

    -- TODO: Can these be merged?
    local cellsChecked = {} -- Array of grid coordinate pairs
    local pieceCellCountBox = {} -- A count of how many of each piece is found within the box, with cells' table references as keys

    for ro = 0, width - 1 do
        for co = 0, height - 1 do
            local checkRow = row + ro
            local checkColumn = column + co

            local cell = playfield:getCell(checkColumn, checkRow)

            if not cell or cell.isGarbage or #cell.flavors ~= 1 then return false end

            pieceCellCountBox[cell] = (pieceCellCountBox[cell] or 0) + 1
            table.insert(cellsChecked, {row = checkRow, column = checkColumn})
        end
    end

    -- TODO: Check if the entirely of every piece found in the box is fully contained within it
    for piece,inBox in pairs(pieceCellCountBox) do
        if pieceCellCountGrid[piece] ~= inBox then return false end
    end

    -- Get all the flavors from the pieces inside the box
    local boxFlavors = {}
    for piece,_ in pairs(pieceCellCountBox) do
        -- Assumes each piece only has one flavor, which was enforced earlier
        table.insert(boxFlavors, piece.flavors[1])
    end

    -- Fill boxes with the new box peice (duplicates are allowed)
    -- TODO: This should be done outside this function
    -- local boxPiece = {flavors = boxFlavors}
    playfield:placePiece(cellsChecked, boxFlavors)
    return true
end

-- WIP
-- DEBT: Box detection is hard-coded and takes shortcuts (including repeated cell checks) to 
-- TODO: Remove magic numbers, have params for min box size, min and max box pieces
-- Returns success
function GameState:makeBoxes()
    local playfield = self.playfield

    -- if #grid < 3 then return end -- Grid is too short to make boxes in

    -- Count the cells of each piece on the grid
    local cellsPerPiece = {}
    for _,_,cell in playfield:eachCell() do
        if cell then
            cellsPerPiece[cell] = (cellsPerPiece[cell] or 0) + 1
        end
    end

    local success
    for column,row,cell in playfield:eachCell() do
        --[[
        TODO: This PLACEHOLDER solution only considers boxes possible with a standard bag, ideally this should be an automatic and customizable check.

        For example, here is one possible issue that could come from the current approach:
        1233
        1223
        1233

        When placing 3, instead of a 4x3 box, it would make a 3x3 box. Ideally it should prioritize the largest possible box.
        There is actually a real issue in the original game, where once piece mutators (sharks) get involed, what type of box if made in this situation depends on whether 1 is on the left or right, with left making a 4x3 and right making a 3x3
        ]]
        -- TODO: Boilerplate.
        success = self:boxAtPosition(cellsPerPiece, column, row, 3, 3) or success
        success = self:boxAtPosition(cellsPerPiece, column, row, 4, 3) or success
        success = self:boxAtPosition(cellsPerPiece, column, row, 5, 3) or success
        success = self:boxAtPosition(cellsPerPiece, column, row, 3, 4) or success
        success = self:boxAtPosition(cellsPerPiece, column, row, 3, 5) or success
        -- TODO: Make grid writing out of boxAtPosition() and move it here
    end
    return success
end

function GameState:step(dt, inputs)
    local bag = self.bag
    local playfield = self.playfield
    local config = self.config

    -- TODO: Parameters need to be far stricter in what's accepted to prevent errors
    dt = dt or 0.0167 -- About ~59.9/sec
    inputs = defaultsTable(inputs, INPUTS_TEMPLATE)


    -- Clear rows to make room if topped out last step
    if self.toppedOut then
        -- DEBT: These magic numbers are meant to be the bottom 10 rows of the playfield. This should be configurable, and adapt to the grid height
        playfield:clearRows({20,19,18,17,16,15,14,13,12,11,10})
        self.toppedOut = false

        -- Drop combo
        self.combo = 0
    end


    -- Get a new piece if there isn't one already
    -- TODO: Make piece a subclass of a new GameElement class, and have all GameElements have a step funtion and be in one table under GameState private
    if not self.activePiece then
        -- If the bag is empty, add a new bag immediately as a fail-safe.
        if #bag == 0 then
            -- TODO: warn()
            self:placeholderNewBag()
        end

        -- TODO: What if bag is empty?
        self.activePiece = ActivePiece.new(config, self, playfield, bag[1].pieceType)
        table.remove(bag, 1)
    end

    -- Rotation Key Debounce
    -- TODO: This should probably be handled by the piece, since it'll need to know how long each was pressed for if it's gonna get rollbacks, and its probably better to put pulse() near where its results are used
    local rotatePress, reverseRotatePress, flipRotatePress
    self.rotateDebounce, rotatePress = pulse(self.rotateDebounce, inputs.rotate)
    self.reverseRotateDebounce, reverseRotatePress = pulse(self.reverseRotateDebounce, inputs.rotateReverse)
    self.flipRotateDebounce, flipRotatePress = pulse(self.flipRotateDebounce, inputs.rotateFlip)

    -- Step the piece
    -- TODO: What if there is no piece?
    local pieceStatus = self.activePiece:_step(dt, inputs, rotatePress, reverseRotatePress, flipRotatePress)
    if pieceStatus == "placed" then
        self.activePiece = nil -- Delete the ActivePiece object after it writes to the Playfield grid

        -- Box-making and line clears
        local boxMade = self:makeBoxes()
        local anyRowsCleared = #playfield:clearFullRows() ~= 0 -- Calls GameState:runRowClearCallbacks(rowsCleared)

        -- Combo
        if boxMade or anyRowsCleared then
            self.comboMovesLeft = config.comboDurationPlacedPieces -- Extend combo
            if anyRowsCleared then
                self.combo = self.combo + 1 -- Increase combo
            end
        else
            self.comboMovesLeft = self.comboMovesLeft - 1
            if self.comboMovesLeft <= 0 then
                self.combo = 0
            end
        end

    elseif pieceStatus == "obstructed spawn" then -- Topped out
        self.toppedOut = true
        self:runTopOutCallbacks()
    end


    -- Make sure the bag is at least the minimum bag size at the end of the step, in case an external script needs access to a certain amount of upcoming pieces.
    while #bag < 9 do -- TODO: Move this magic number to config
        self:placeholderNewBag()
    end
end


return GameState