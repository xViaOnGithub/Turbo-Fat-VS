local newCellGroup = require("src.puzzle.src.GameState.Playfield.CellGroup.factory")
local garbageFlavor = require("src.puzzle.src.GameState.garbage").getFlavor()


--- In the grid, the top level of grid is an array of tables that represent rows
--- In thse row tables, a filled cell is a cell group table, an unfilled call is false, and a non-existant cell is nill (gaps are allowed inside rows)\
--- TODO: Rewrite a new description
local Playfield = {}
Playfield.__index = Playfield


-----------------------
--  CELL OPERATIONS  --
-----------------------
--#region


--- Returns the contents of a cell:
---  - A CellGroup table if the cell is filled
---  - false if the cell is empty
---  - nil if the cell does not exist
function Playfield:getCell(column, row)
    if self.grid[row] then
        return self.grid[row][column]
    end
end


--- Returns a function to iterates through each cell of the playfield in a for loop.
--- Also provides adjacent connections as booleens if `getNeighbors` is set.
--- 
--- Examples:
---  - `for column, row, cell in Playfield:eachCell() do ...`
---  - `for column, row, cell, upNeighbor, downNeighbor, leftNeighbor, rightNeighbor in foo:eachCell(true) do ...`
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

        --[[TODO: Would this be cleaner if I just left getNeighbors always on? or maybe theres a cleaner way to do this...?
            Maybe Playfield could attach metadata to CellGroups containing what cell positions it occupies? That could cause issues when
            shifting rows around, though. Perhaps connections could be cached?
            
            Is this even actually a problem or am I trying to optimize something that runs fine?!]]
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


--- Generates a new CellGroup from an array of Flavor objects and writes it to cells at the provided positions.
--- 
--- Example:
---  - `Playfield:placePiece({{column = 2, row = 1}, ...}, {Flavor1, ...})`
-- TODO: Rename to "fillCells"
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


--- Clears the contents of cells by writing false to them.
--- 
--- Example:
---  - `Playfield:clearCells({{column = 2, row = 1}, ...})`
function Playfield:clearCells(positionsTable)
    for _,v in ipairs(positionsTable) do
        if self:getCell(v.column, v.row) ~= nil then
            self.grid[v.row][v.column] = false
        else
            error("Couldn't clear cell at column " .. tostring(v.column) .. " of row " .. tostring(v.row) .. "; out of bounds" )
        end
    end
end



--#endregion
----------------------
--  ROW OPERATIONS  --
----------------------
--#region
-- TODO: Rewrite descriptions within this region


-- Only for use in this script
-- TODO: Phase this out; Instead, have GameState do this and just send full row indexes to GameState
function Playfield:runRowClearCallback(ri, rv)
    local game = self.game
    local ck

    game:runRowClearCallbacks(ri, self:eachCellInRow(ri))
end

--- Returns a function to iterates through each cell of a row in a for loop.
--- 
--- Example:
--- ```
--- local rowIndex = 1
--- for columnIndex, cell in Playfield:eachCellInRow(rowIndex) do
---     ...
--- ```
function Playfield:eachCellInRow(rowIndex)
    local row = self.grid[rowIndex]
    local columnIndex
    return function()
        local cell
        columnIndex, cell = next(row, columnIndex)
        return columnIndex, cell and cell.public--[[CellGroup's public metadata]]
    end
end


--- Deletes an entire row(s), then shifts each row above it downwards and add a new empty row to the top.
--- Will run row clear callbacks if runCallbacks is set.
--- 
--- Example:
---  - `Playfield:clearRows({1, 3}, true)`
-- TODO: Decouple from callbacks, make a function to iterate through an entire row (might be similar to eachCell()?)
function Playfield:clearRows(rowIndexes, runCallbacks)
    local grid = self.grid

    -- Make a table where the row indexes are keys, since that's easier to test for
    local rowIndexesAsKeys = {} -- TODO: Is there a better name for this?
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
            -- TODO: Instead of destorying rows, maybe this could clear them with and then shift cells above it downwards?
            table.remove(grid, ri)
            table.insert(grid, 1, {false,false,false,false,false,false,false,false,false}) -- TODO: This part shouldnt be hardcoded
        end
    end
end


--- Returns an array containing the indexes of every row that is has no empty cells.
--- Rows that contain garbage are also excluded.
--- 
--- If there are no full rows, the returned table will be empty.
--- 
--- Example:
---  - `local fullRowIndexes = Playfield:getFullRows()`
function Playfield:getFullRows()
    local grid = self.grid
    local fullRowIndexes = {}

    -- Store the index of every full row
    for ri,rv in ipairs(grid) do
        local emptyCellFound

        for _, cell in pairs(rv) do
            emptyCellFound = emptyCellFound or not (cell and not (cell.flavors[1] == garbageFlavor) --[[TODO: Make detecting if a cell is garbage it's own function]])
        end

        if not emptyCellFound then
            table.insert(fullRowIndexes, ri)
        end
    end

    return fullRowIndexes
end



--#endregion
-----

return Playfield