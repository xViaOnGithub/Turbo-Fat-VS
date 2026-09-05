local registry = require("luafat.registry")
local pulse = require("luafat.pulse")

local Piece = require("luafat.Piece.Piece")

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
}

------------------------
--  HELPER FUNCTIONS  --
------------------------

-- [[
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
        


---------------
--  PRIVATE  --
---------------

local Private = {}
Private.__index = Private


-- TODO: Clean this up

-- No good very bad PLACEHOLDER function
-- TODO: Clean this up and make it data-driven
function Private:placeholderNewBag()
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


function Private.new(public, pieceTypes, config)
    local self = {
        public = public,

        currentPiece = nil, -- TODO: Replace with a table that can hold game elements like pieces and non-piece entities
        pieceTypes = pieceTypes, -- PLACEHOLDER holds piecetypes of certain keys, all others will be ignored for now
        newPieceCooldown = 0, -- PLACEHOLDER for a proper warm-up between pieces, so pressing lock doesnt immeadiately place like ten pieces

        -- Input debounces
        rotateDebounce        = false,
        reverseRotateDebounce = false,
        flipRotateDebounce    = false,

        -- Callbacks
        rowClearCallbacks = {},
    }

    self.config = defaultsTable(config, CONFIG_TEMPLATE)

    -- TODO: Make grid configurable and an object
    -- The top level of grid is an array of tables that represent rows. In thse row tables, a filled cell is a table, an unfilled call is false, and a non-existant cell is nill (gaps are allowed inside rows)
    self.grid = generateGrid(9, 20)

    -- TODO: Currently unused
    -- An array with weak values containing the tables of all placed pieces
    self.gridPieces = setmetatable({}, {__mode='v'})


    setmetatable(self, Private)

    self:placeholderNewBag() -- Ran after the metatable is set, creates self.bag and self.bagEntryCounter
    return self
end

-- Returns nil if the slot doesn't exist. Otherwise, returns grid units data.
-- Called by Piece, and when clearing lines
-- TODO: Should be column, row to be consistant with other functions
function Private:_getGridUnit(row, column)
    if self.grid[row] then
        return self.grid[row][column]
    else
        return nil
    end
end

-- == Running callbacks == --

-- TODO: Pass the index of the row into it
-- TODO: Should this be part of Private:clearEmptyRows()?
function Private:runRowClearCallbacks()
    for _, v in pairs(self.rowClearCallbacks) do
        v()
    end
end



-- TODO Make customizable?
-- DEBT super unoptinized
-- TODO Return success? Return info on box created?
function Private:boxAtPosition(pieceCellCountGrid, row, column, width, height)
    local grid = self.grid

    -- TODO: Can these be merged?
    local cellsChecked = {} -- Array of grid coordinate pairs
    local pieceCellCountBox = {} -- A count of how many of each piece is found within the box, with cells' table references as keys

    for ro = 0, width - 1 do
        for co = 0, height - 1 do
            local checkRow = row + ro
            local checkColumn = column + co

            local cell = self:_getGridUnit(checkRow, checkColumn)

            if not cell or cell.isGarbage or #cell.flavors ~= 1 then return end

            pieceCellCountBox[cell] = (pieceCellCountBox[cell] or 0) + 1
            table.insert(cellsChecked, {r = checkRow, c = checkColumn})
        end
    end

    -- TODO: Check if the entirely of every piece found in the box is fully contained within it
    for piece,inBox in pairs(pieceCellCountBox) do
        if pieceCellCountGrid[piece] ~= inBox then return end
    end

    -- Get all the flavors from the pieces inside the box
    local boxFlavors = {}
    for piece,_ in pairs(pieceCellCountBox) do
        -- Assumes each piece only has one flavor, which was enforced earlier
        table.insert(boxFlavors, piece.flavors[1])

    end

    -- Fill boxes with the new box peice (duplicates are allowed)
    -- TODO: This should be done outside this function
    local boxPiece = {flavors = boxFlavors}
    for k,v in pairs(cellsChecked) do
        grid[v.r][v.c] = boxPiece
    end
end

-- WIP
-- DEBT: Box detection is hard-coded and takes shortcuts (including repeated cell checks) to 
-- TODO: Remove magic numbers, have params for min box size, min and max box pieces
function Private:makeBoxes()
    local grid = self.grid

    -- if #grid < 3 then return end -- Grid is too short to make boxes in

    -- Count the cells of each piece on the grid
    local cellsPerPiece = {}
    for _,row in ipairs(grid) do -- TODO: I iterate through the entire grid pretty often. Maybe there could be a function for this?
        for _,cell in pairs(row) do
            if type(cell) == "table" then
                cellsPerPiece[cell] = (cellsPerPiece[cell] or 0) + 1
            end
        end
    end

    for ri,rv in ipairs(grid) do
        for ck,_ in pairs(grid[ri]) do
            --[[
            TODO: This PLACEHOLDER solution only considers boxes possible with a standard bag, ideally this should be an automatic and customizable check.

            For example, here is one possible issue that could come from the current approach:
            1233
            1223
            1233

            When placing 3, instead of a 4x3 box, it would make a 3x3 box. Ideally it should prioritize the largest possible box.
            There is actually a real issue in the original game, where once piece mutators (sharks) get involed, what type of box if made in this situation depends on whether 1 is on the left or right, with left making a 4x3 and right making a 3x3
            ]]
            self:boxAtPosition(cellsPerPiece, ri, ck, 3, 3)
            self:boxAtPosition(cellsPerPiece, ri, ck, 4, 3)
            self:boxAtPosition(cellsPerPiece, ri, ck, 5, 3)
            self:boxAtPosition(cellsPerPiece, ri, ck, 3, 4)
            self:boxAtPosition(cellsPerPiece, ri, ck, 3, 5)
            -- TODO: Make grid writing out of boxAtPosition() and move it here
        end
    end
end





-- Returns the indexes of the cleared rows, in order
function Private:clearEmptyRows()
    local grid = self.grid
    local fullRows = setmetatable({}, {__mode="k"}) -- Weak keys
    local fullRowIndexes = {} -- For output and checking how many rows to re-add

    -- Store the index of every full row
    for ri,rv in ipairs(grid) do
        local emptyCellFound

        for _, cell in pairs(rv) do
            emptyCellFound = emptyCellFound or not cell
        end

        if not emptyCellFound then
            fullRows[rv] = true
            table.insert(fullRowIndexes, ri)
        end
    end

    for i = #grid, 1, -1 do -- Rows are stored in an array; Loop backwards to safely delete entires while iterating
        local row = grid[i]

        if fullRows[row] then
            for _,cell in pairs(row) do -- Columns within a row are not an array
                if cell.flavors and #cell.flavors == 1 then -- Only turn placed pieces with one flavor to garbage TODO: Should being able to become garbage be a flag? Maybe the existance of cell.isGarbage could imply that a piece can be turned into garbage?
                    cell.isGarbage = true
                end
            end

            -- Delete the row
            -- The garbage collector will catch placed pieces that are fully deleted
            table.remove(grid, i)
        end
    end

    -- Insert new empty rows at the top of the playfield
    for i = 1, #fullRowIndexes do
        table.insert(grid, 1, {false,false,false,false,false,false,false,false,false}) -- TODO: This part shouldnt be hardcoded
    end

    return fullRowIndexes
end

--------------
--  PUBLIC  --
--------------

local GameState = {}
GameState.__index = GameState


function GameState.new(pieceType, config)
    local self = {}
    setmetatable(self, GameState)
    registry[self] = Private.new(self, pieceType, config)

    return self
end


-- == CALLBACKS ==

function GameState:onRowClear(functionToRun)
    local private = registry[self]
    if type(functionToRun) == "function" then
        table.insert(private.rowClearCallbacks, functionToRun)
    else
        error( "Expected function, got " .. type(functionToRun), 2)
    end
end





-- ==

-- WIP
function GameState:step(dt, inputs)
    local private = registry[self]
    local bag = private.bag

    -- TODO: Parameters need to be far stricter in what's accepted to prevent errors
    dt = dt or 0.0167 -- About ~59.9/sec
    inputs = defaultsTable(inputs, INPUTS_TEMPLATE)

    -- Get a new piece if there isn't one already
    -- TODO: Make piece a subclass of a new GameElement class, and have all GameElements have a step funtion and be in one table under GameState private
    -- TODO: private.newPieceCooldown is just a placeholder for new piece objects having a warm-up period; usually a new piece should be created as soon as a step starts without one 
    if not private.currentPiece then
        if private.newPieceCooldown > 0 then
            private.newPieceCooldown = private.newPieceCooldown - dt
        else
            -- If the bag is empty, add a new bag immediately as a fail-safe.
            if #bag == 0 then
                -- TODO: warn()
                private:placeholderNewBag()
            end

            -- PLACEHOLDER for bag logic
            private.currentPiece = Piece.new(private, bag[1].pieceType)
            table.remove(bag, 1)

            -- PLACEHOLDER game over logic
            -- TODO: Dont run that function from this script…!
            if not private.currentPiece:_move() then
                error("Game over!")
            end

            private.newPieceCooldown = 0.5
        end
    end

    -- Rotation Key Debounce
    -- TODO: This should probably be handled by the piece, since it'll need to know how long each was pressed for if it's gonna get rollbacks, and its probably better to put pulse() near where its results are used
    local rotatePress, reverseRotatePress, flipRotatePress
    self.rotateDebounce, rotatePress = pulse(self.rotateDebounce, inputs.rotate)
    self.reverseRotateDebounce, reverseRotatePress = pulse(self.reverseRotateDebounce, inputs.rotateReverse)
    self.flipRotateDebounce, flipRotatePress = pulse(self.flipRotateDebounce, inputs.rotateFlip)

    -- Step the piece, if it exists
    if private.currentPiece and private.currentPiece:_step(dt, inputs, rotatePress, reverseRotatePress, flipRotatePress) then
        private.currentPiece = nil
    end

    private:makeBoxes()

    local rowsCleared = private:clearEmptyRows()
    if #rowsCleared > 0 then
        private:runRowClearCallbacks()
    end

    -- Make sure the bag is at least the minimum bag size at the end of the step, in case an external script needs access to a certain amount of upcoming pieces.
    while #bag < 9 do -- TODO: Move this magic number to config
        private:placeholderNewBag()
    end
end

-- PLACEHOLDER solution for rendering
-- TODO: Maybe pass some of these as return values
-- TODO: DO NOT EXPOSE PRIVATE TABLES
-- TODO: This should be rewritten anyways to give what is needed for rendering and nothing else
function GameState:getGridAndPiece()
    local private = registry[self]

    if private.currentPiece then
        return private.grid, private.currentPiece:_getUnits(), 1 - (private.currentPiece.lockTimer / private.config.lockTimerSeconds), private.currentPiece:_maxSingleDirectionMoveDistance("down"), private.currentPiece.verticalMovement.getSquishDropDistance(), private.currentPiece.type.flavor
    else
        return private.grid, {}, 0, 0, 0, nil
    end
end

-- Use in a for loop
-- Index, piece type, what # piece it is, what # bag it is
function GameState:eachBagItem()
    local bag = registry[self].bag
    local i = 0
    return function()
        i = i + 1
        if i <= #bag then
            local bagEntry = bag[i]
            return i, bagEntry.pieceType, bagEntry.pieceCounter, bagEntry.bagCounter
        end
    end
end

-- For use in for loop
-- TODO: What happens if this is called but there are no rows in grid?
function GameState:eachGridCell()
    local grid = registry[self].grid
    local rk, ck

    -- Get the first grid row that exists
    rk = next(grid)

    return function()
        local cell
        ck, cell = next(grid[rk], ck)

        -- Start iterating the next row if the current one is out of columns; Return if out of rows
        while not ck do
            rk = next(grid, rk) -- Next row
            if not rk then return end -- Return if out of rows
            ck, cell = next(grid[rk], ck) -- Next column
        end

        -- Returns column key, row key, is empty?, is garbage?, flavors, up neighbor, down neighbor, left neighbor, right neighbor
        -- TODO: Make neighbor detection it's own function to prevent boilerplate here
        if cell then
            -- Send a copy of flavors instead of the actual array to prevent modifications
            -- TODO: Cache this per unique piece to save resources?
            local safeFlavorsCopy = {}
            for _,v in pairs(cell.flavors) do
                table.insert(safeFlavorsCopy, v)
            end

            return ck, rk, false, cell.isGarbage, safeFlavorsCopy, grid[rk-1] and grid[rk-1][ck] == cell, grid[rk+1] and grid[rk+1][ck] == cell, grid[rk][ck-1] == cell, grid[rk][ck+1] == cell
        else -- Cell is empty
            return ck, rk, true
        end 
    end
end


return GameState