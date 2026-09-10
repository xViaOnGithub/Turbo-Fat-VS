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
        gridPieces = setmetatable({}, {__mode='k'}) -- Weak keys, keeps track of all placed pieces in the grid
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

------------------------------
--  FOR USE IN ActivePiece  --
------------------------------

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



-----

return Playfield