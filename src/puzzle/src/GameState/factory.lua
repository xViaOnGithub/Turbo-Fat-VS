local bridge = require("src.puzzle.src.utils.bridge") -- TODO: Change how this module works

local privateGameState = require("src.puzzle.src.GameState.init")
local publicGameState = require("src.puzzle.src.GameState.public")

return function (pieceTypes, config)
    local private = privateGameState.new(pieceTypes, config) -- TODO Move the rest of GameState.new() here
    local public = bridge.createPublic(private, publicGameState)
    private.public = public
    return private, public
end