local bridge = require("src.puzzle.src.utils.bridge")

local privateMeta = require("src.puzzle.src.Flavor.init")
local publicMeta = require("src.puzzle.src.Flavor.public")

local function newPrivate()
    return setmetatable({}, privateMeta)
end

return function ()
    local private = newPrivate()
    local public = bridge.createPublic(private, publicMeta)
    private.public = public
    return private, public
end