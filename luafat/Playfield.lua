-- In the grid, the top level of grid is an array of tables that represent rows. In thse row tables, a filled cell is a table, an unfilled call is false, and a non-existant cell is nill (gaps are allowed inside rows
--[[
TODO List:
- piece should query through this object's functions instead of GameState, and should have a pointer here
- all grid manipulation should be here
- consistantly use the column, row format
]]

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


----------------------------
--  FOR USE IN GameState  --
----------------------------

-- TODO: have private data in registry like GameState and Piece
function Playfield.new(gameStatePrivate)
    local self = {
        --game = gameStatePrivate,

        -- TODO: Is there a better way to store these?
        grid = generateGrid(9, 20), -- TODO: Add size to config
        gridPieces = setmetatable({}, {__mode='k'}) -- Weak keys, keeps track of all placed pieces in the grid; TODO: Is this actually used...?
    }

    return setmetatable(self, Playfield)
end



----------------------------
--  FOR USE IN   --
----------------------------

-- Returns nil if the cell doesn't exist, or false if the cell is empty.
function Playfield:getCell(column, row)
    if self.grid[row] then
        return self.grid[row][column]
    else
        return nil
    end
end

-- positionsTable should be an array of tables with two keys, row and column
function Playfield:placePiece(pieceData, positionsTable)
    -- TODO: Validate pieceData, perhaps add it's fields to PieceType, or maybe make a PieceFlavor class?
    for _,v in ipairs(positionsTable) do
        if self:getCell(v.column, v.row) ~= nil then
            self.grid[v.row][v.column] = pieceData
            self.gridPieces[pieceData] = true
        else
            error("Couldn't place piece " .. tostring(pieceData) .. " at column " .. tostring(v.column) .. " of row " .. tostring(v.row) .. "; out of bounds" )
        end
    end
end

-- For use in a for loop
-- NOTE: This function exposes piece tables; It is NOT immeadiately safe to pass outside the module!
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

        if getNeighbors then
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


-----

return Playfield