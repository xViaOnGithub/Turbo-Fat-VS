-- TODO: Should values be weak too?
local privateOf = setmetatable({}, {__mode = "k"}) -- Key is public, value is private; Used to find the private from a public

local T = {}

-- Returns the new public table
function T.createPublic(private, metatable)
    -- local public = {__metatable = metatable}
    local public = setmetatable({}, metatable)
    privateOf[public] = private -- So getPrivate() can find the private
    return public
end

function T.getPrivate(self)
    return privateOf[self]
end

return T