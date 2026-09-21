local garbageFlavor = require("src.puzzle.src.Flavor.factory")()
local T = {}

function T.getFlavor()
    return garbageFlavor
end


-- TODO: What to do if column is full? Maybe add some sort of garbage queue?
function T.drop(gameState, column)
    print(column)

    local r = 0
    repeat
        r = r + 1
    until gameState.playfield:getCell(column, r + 1) ~= false


    gameState.playfield:placePiece({{
        column = column,
        row = r
    }}, {garbageFlavor})
end


return T