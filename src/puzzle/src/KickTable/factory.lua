local bridge = require("src.puzzle.src.utils.bridge")

local privateMeta = require("src.puzzle.src.KickTable.init")
local publicMeta = require("src.puzzle.src.KickTable.public")

local function newPrivate(kicks)
    return setmetatable({kicks = kicks}, privateMeta)
end

return function(kicks)
    local private = newPrivate(kicks)
    local public = bridge.createPublic(private, publicMeta)
    private.public = public
    return private, public
end