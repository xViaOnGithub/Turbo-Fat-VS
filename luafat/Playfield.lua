-- In the grid, the top level of grid is an array of tables that represent rows. In thse row tables, a filled cell is a table, an unfilled call is false, and a non-existant cell is nill (gaps are allowed inside rows
--[[
TODO List:
- piece should query through this object's functions instead of GameState, and should have a pointer here
- all grid manipulation should be here
]]

local T = {}
T.__index = T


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

function T.new(gameStatePrivate)
    local self = {
        game = gameStatePrivate,
        grid = generateGrid(9, 20) -- TODO: Add to config
    }

    return setmetatable(self, T)
end


return T