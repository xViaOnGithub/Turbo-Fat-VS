local bridge = require("src.puzzle.src.utils.bridge") -- TODO: Change how this module works

local privateMeta = require("src.puzzle.src.GameState.Playfield.CellGroup.init")
local publicMeta = require("src.puzzle.src.GameState.Playfield.CellGroup.public")

local function newPrivate(flavorsArray, unbreakable, garbage)
    local self = setmetatable({
        flavors = flavorsArray
    }, privateMeta)

    if unbreakable then
        self.canBeBroken = false
    end

    if garbage then
        self.garbage = true
    end

    return self
end

-- Setting unbreakable will prevent the CellGroup from being marked broken when a cell containing it is removed 
return function (flavorsArray, unbreakable, garbage)
    local private = newPrivate(flavorsArray, unbreakable, garbage)
    local public = bridge.createPublic(private, publicMeta)
    private.public = public
    return private, public
end