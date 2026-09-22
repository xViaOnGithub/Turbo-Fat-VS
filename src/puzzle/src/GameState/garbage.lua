local garbageFlavor = require("src.puzzle.src.Flavor.factory")()
local T = {}


-- TODO: What to do if column is full? Maybe add some sort of garbage queue?
return function(gameState, column)
    print(column)

    local r = 0
    repeat
        r = r + 1
    until gameState.playfield:getCell(column, r + 1) ~= false


    -- TODO: Maybe it would be better if there was some sort of "place this CellGroup" function?
    gameState.playfield:placePiece({{
        column = column,
        row = r
    }}, {garbageFlavor}, false, true)
end