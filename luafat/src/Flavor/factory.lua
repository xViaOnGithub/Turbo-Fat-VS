local bridge = require("luafat.src.utils.bridge")

local privateMeta = require("luafat.src.Flavor.init")
local publicMeta = require("luafat.src.Flavor.public")

local function newPrivate()
    return setmetatable({}, privateMeta)
end

return function ()
    local private = newPrivate()
    local public = bridge.createPublic(private, publicMeta)
    private.public = public
    return private, public
end