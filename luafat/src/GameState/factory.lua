local bridge = require("luafat.src.utils.bridge") -- TODO: Change how this module works

local privateGameState = require("luafat.src.GameState.init")
local publicGameState = require("luafat.src.GameState.public")

return function (pieceTypes, config)
    local private = privateGameState.new(pieceTypes, config) -- TODO Move the rest of GameState.new() here
    local public = bridge.createPublic(private, publicGameState)
    private.public = public
    return private, public
end