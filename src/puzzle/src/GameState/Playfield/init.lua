local newCellGroup = require("src.puzzle.src.GameState.Playfield.CellGroup.factory")
local garbageFlavor = require("src.puzzle.src.GameState.garbage").getFlavor()


--- In the grid, the top level of grid is an array of tables that represent rows
--- In thse row tables, a filled cell is a cell group table, an unfilled call is false, and a non-existant cell is nill (gaps are allowed inside rows)
local Playfield = {}
Playfield.__index = Playfield


-----------------------
--  CELL OPERATIONS  --
-----------------------
--#region


-- Returns a cell group, nil if the cell doesn't exist, or false if the cell is empty.
-- TODO: Return nil is implied, so the else part can be removed
function Playfield:getCell(column, row)
    if self.grid[row] then
        return self.grid[row][column]
    else
        return nil
    end
end


-- Iterates through each cell of the playfield when used in a for loop.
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


-- positionsTable should be an array of tables with two keys, row and column]
-- ... is Flavors
-- TODO: New cell group data should be created in this function, using some sort if template. Maybe it could be part of or derived from PieceType...?
-- TODO: Rename to something like "fillCells"
function Playfield:placePiece(positionsTable, flavorsArray)
    local cellGroup = newCellGroup(flavorsArray)

    for _,v in ipairs(positionsTable) do
        if self:getCell(v.column, v.row) ~= nil then
            self.grid[v.row][v.column] = cellGroup
        else
            error("Couldn't place cell group " .. tostring(cellGroup) .. " at column " .. tostring(v.column) .. " of row " .. tostring(v.row) .. "; out of bounds" )
        end
    end
end


-- TODO: Rename to something like clearCells
function Playfield:destroyCells(positionsTable)
    for _,v in ipairs(positionsTable) do
        if self:getCell(v.column, v.row) ~= nil then
            self.grid[v.row][v.column] = false
        else
            error("Couldn't place destroy cell at column " .. tostring(v.column) .. " of row " .. tostring(v.row) .. "; out of bounds" )
        end
    end
end



--#endregion
----------------------
--  ROW OPERATIONS  --
----------------------
--#region



-- Only for use in this script
-- TODO: Phase this out; Instead, have GameState do this and just send full row indexes to GameState
function Playfield:runRowClearCallback(ri, rv)
    local game = self.game
    local ck

    game:runRowClearCallbacks(ri, function()
        local cell
        ck, cell = next(rv, ck)

        return ck, cell and cell.public--[[CellGroup's public metadata]]
    end)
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
-- TODO: Decouple this from Playfield:clearRows(); Just have this function return the indexes of full rows
function Playfield:clearFullRows()
    local grid = self.grid
    local fullRowIndexes = {} -- For output and checking how many rows to re-add

    -- Store the index of every full row
    for ri,rv in ipairs(grid) do
        local emptyCellFound

        for _, cell in pairs(rv) do
            emptyCellFound = emptyCellFound or not (cell and not (cell.flavors[1] == garbageFlavor))
        end

        if not emptyCellFound then
            table.insert(fullRowIndexes, ri)
        end
    end

    self:clearRows(fullRowIndexes, true) -- With callbacks

    return fullRowIndexes
end



--#endregion
-----

return Playfield