local pulse = require("src.puzzle.src.utils.pulse")

local newActivePiece = require("src.puzzle.src.GameState.ActivePiece.factory")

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


-----------------
--  GameState  --
-----------------

local GameState = {
    activePiece = nil, -- TODO: Replace with a table that can hold game elements like pieces and non-piece entities

    -- Input debounces
    rotateDebounce        = false,
    reverseRotateDebounce = false,
    flipRotateDebounce    = false,

    garbageQueue = {}, -- Index is the column, key is how much garbage

    toppedOut = false -- Set when a piece is obstructed when it spawns, to run a callback and make room at the begining of the next step
}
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


-- == Callbacks == -- TODO Move to it's own script

function GameState:newPlaceCallback(functionToRun)
    table.insert(self.placeCallbacks, functionToRun)
end

-- TODO: Needs to safely pass what rows have been cleared, along with an iterator for each row cleared! And if boxes were made and where/what
function GameState:runPlaceCallbacks(fullRowIndexes, boxMade)
    local playfield = self.playfield

    -- TODO: Make this a helper function defined once
    local eachFullRow = function()
        local i = 0
        local max = #fullRowIndexes
        return function()
            i = i + 1
            if not (i > max) then
                return fullRowIndexes[i], function() return playfield:eachCellInRow(fullRowIndexes[i]) end
            end
        end
    end

    for _, v in ipairs(self.placeCallbacks) do
        v(eachFullRow, boxMade)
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

            if not cell or cell.broken or cell.garbage or #cell.flavors ~= 1 then return false end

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

---------------
--  GARBAGE  --
---------------
--#region

function GameState:placeGarbage()
    local playfield = self.playfield
    local garbageQueue = self.garbageQueue

    for column, _ in pairs(garbageQueue) do
        while garbageQueue[column] > 0 do
            -- Find how far down the cell can "fall"
            local row = 0
            repeat
                row = row + 1
            until playfield:getCell(column, row + 1) ~= false

            -- Skip this row if there is no room to place garbage at the top
            if row == 0 then break end

            garbageQueue[column] = garbageQueue[column] - 1

            self.playfield:placePiece({{
                column = column,
                row = row
            }}, {}, false, true)
        end

    end
end





--#endregion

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
        self.activePiece = newActivePiece(config, playfield, bag[1].pieceType)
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
        local fullRowIndexes = playfield:getFullRows()

        self:runPlaceCallbacks(fullRowIndexes, boxMade) -- TODO: Needs to pass row clear and box creation results

        playfield:clearRows(fullRowIndexes)

        -- Garbage
        -- TODO: Make this a public function and call it from outside the module
        -- local garbageTargetArea = math.random(0, 2)
        -- self.garbageQueue[garbageTargetArea * 3 + 1] = (self.garbageQueue[garbageTargetArea * 3 + 1] or 0) + 1
        -- self.garbageQueue[garbageTargetArea * 3 + 2] = (self.garbageQueue[garbageTargetArea * 3 + 2] or 0) + 1
        -- self.garbageQueue[garbageTargetArea * 3 + 3] = (self.garbageQueue[garbageTargetArea * 3 + 3] or 0) + 1
        self.garbageQueue[1] = (self.garbageQueue[1] or 0) + 1

        self:placeGarbage()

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