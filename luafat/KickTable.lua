local registry = require("luafat.registry")

---------------
--  PRIVATE  --
---------------

local Private = {}
Private.__index = Private

function Private.new(kicks)
    return setmetatable(kicks, Private)
end

--------------
--  PUBLIC  --
--------------

local KickTable = {}
KickTable.__index = KickTable

function KickTable.new(kicks)
    local self = setmetatable({}, KickTable)

    -- Store the raw kick offsets and shape transitions in the private registry
    registry[self] = Private.new(kicks)

    return self
end

return KickTable
