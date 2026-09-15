local CellGroup = require("luafat.CellGroup")

-- In the grid, the top level of grid is an array of tables that represent rows. In thse row tables, a filled cell is a cell group table, an unfilled call is false, and a non-existant cell is nill (gaps are allowed inside rows)
-- TODO: Make cell groups their own class!

local Playfield = {}
Playfield.__index = Playfield


----------------
--  INTERNAL  --
----------------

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


---------------------------------
--    --
---------------------------------

-- Only for use in this script
function Playfield:runRowClearCallback(ri, rv)
    local game = self.game
    local ck

    game:runRowClearCallbacks(ri, function()
        local cell
        ck, cell = next(rv, ck)

        return ck, cell and cell.public--[[CellGroup's public metadata]]
    end)
end


-- TODO: have private data in registry like GameState and Piece
function Playfield.new(gameState)
    local self = {
        game = gameState,

        -- TODO: Is there a better way to store these?
        grid = generateGrid(9, 20), -- TODO: Add size to config
        --[[
        self.publicCellGroupMetadata = setmetatable({}, {__mode='k'}) -- Holds public cell group metadata (will be a reference in the CellGroup class once it's added)
        --]]
    }

    return setmetatable(self, Playfield)
end

-- Returns a cell group, nil if the cell doesn't exist, or false if the cell is empty.
function Playfield:getCell(column, row)
    if self.grid[row] then
        return self.grid[row][column]
    else
        return nil
    end
end

-- positionsTable should be an array of tables with two keys, row and column
-- TODO: New cell group data should be created in this function, using some sort if template. Maybe it could be part of or derived from PieceType...?
-- TODO: Rename to reflect new "cell group" terminology
function Playfield:placePiece(newCellGroupData, positionsTable)
    local newCellGroup = CellGroup.new(newCellGroupData)

    for _,v in ipairs(positionsTable) do
        if self:getCell(v.column, v.row) ~= nil then
            self.grid[v.row][v.column] = newCellGroup
        else
            error("Couldn't place cell group " .. tostring(newCellGroup) .. " at column " .. tostring(v.column) .. " of row " .. tostring(v.row) .. "; out of bounds" )
        end
    end

    --[[
    -- Create a public table can assign
    self.publicCellGroupMetadata[newCellGroup] = {}

    -- TODO: Maybe add some sort of callback here so external scripts can attach their metadata to the cell group on place?
    --]]
end

-- For use in a for loop
-- Enable publicMode to get CellGroups' public tables
function Playfield:eachCell(getNeighbors)
    local grid = self.grid

    local row = 1
    local column

    return function()
        local cell
        column, cell = next(grid[row], column)

        -- Start iterating the next row if the current one is out of columns; Return if out of rows
        while not column do
            row = row + 1 -- Next row
            if row > #grid then return end -- Return if out of rows
            column, cell = next(grid[row], column) -- Next column
        end

        -- TODO: Would this be cleaner if I just left getNeighbors always on? or maybe theres a cleaner way to do this...?
        if getNeighbors and cell then
            -- TODO: Make this it's own function? Playfield:getCellGroupNeighbors()?
            local upNeighbor    = cell == self:getCell(column, row - 1)
            local downNeighbor  = cell == self:getCell(column, row + 1)
            local leftNeighbor  = cell == self:getCell(column - 1, row)
            local rightNeighbor = cell == self:getCell(column + 1, row)
            return column, row, cell, upNeighbor, downNeighbor, leftNeighbor, rightNeighbor
        else
            return column, row, cell
        end
    end
end

-- Accepts an array of indexes
function Playfield:clearRows(rowIndexes, runCallbacks)
    local grid = self.grid

    -- Make a table where the row indexes are keys, since that's easier to test for
    local rowIndexesAsKeys = {}
    for _,ri in ipairs(rowIndexes) do
        rowIndexesAsKeys[ri] = true
    end

    for ri,rv in ipairs(grid) do
        if rowIndexesAsKeys[ri] then
            if runCallbacks then self:runRowClearCallback(ri, rv) end

            -- Turn any single-favored pieces in this line into garbage
            for _,cellGroup in pairs(rv) do
                if cellGroup and cellGroup.flavors and #cellGroup.flavors == 1 then -- Only turn cell groups with one flavor to garbage TODO: Should being able to become garbage be a flag? Maybe the existance of cellGroup.isGarbage could imply that a piece can be turned into garbage?
                    cellGroup.isGarbage = true
                end
            end

            -- Delete the row and insert a new one at the begining
            table.remove(grid, ri)
            table.insert(grid, 1, {false,false,false,false,false,false,false,false,false}) -- TODO: This part shouldnt be hardcoded
        end
    end
end

-- Returns the indexes of the cleared rows, in order, as an array
function Playfield:clearFullRows()
    local grid = self.grid
    local fullRowIndexes = {} -- For output and checking how many rows to re-add

    -- Store the index of every full row
    for ri,rv in ipairs(grid) do
        local emptyCellFound

        for _, cellGroup in pairs(rv) do
            emptyCellFound = emptyCellFound or not cellGroup
        end

        if not emptyCellFound then
            table.insert(fullRowIndexes, ri)
        end
    end

    self:clearRows(fullRowIndexes, true) -- With callbacks
end

-----

return Playfield