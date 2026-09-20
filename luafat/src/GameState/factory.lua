local public = require("luafat.src.utils.public") -- TODO: Change how this module works

local privateGameState = require("luafat.src.GameState.init")
local publicGameState = require("luafat.src.GameState.public")

return function (pieceTypes, config)
    local newPrivateGameState = privateGameState.new(pieceTypes, config)

    local newPublicGameState = public.createPublic(newPrivateGameState, publicGameState)
    newPrivateGameState.public = newPublicGameState

    return newPrivateGameState, newPublicGameState
end