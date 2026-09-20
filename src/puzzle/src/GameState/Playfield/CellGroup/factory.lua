local bridge = require("src.puzzle.src.utils.bridge") -- TODO: Change how this module works

local privateMeta = require("src.puzzle.src.GameState.Playfield.CellGroup.init")
local publicMeta = require("src.puzzle.src.GameState.Playfield.CellGroup.public")

local function newPrivate(flavorsArray)
    return setmetatable({
        flavors = flavorsArray
    }, privateMeta)
end

return function (flavorsArray)
    local private = newPrivate(flavorsArray)
    local public = bridge.createPublic(private, publicMeta)
    private.public = public
    return private, public
end