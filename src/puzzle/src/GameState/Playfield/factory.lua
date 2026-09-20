local bridge = require("src.puzzle.src.utils.bridge")

local privateMeta = require("src.puzzle.src.GameState.Playfield.init")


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



return function(gameState)
    return setmetatable({
        game = gameState,
        grid = generateGrid(9, 20), -- TODO: Add size to config
    }, privateMeta)
end