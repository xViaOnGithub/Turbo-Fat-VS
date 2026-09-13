local registry = require("luafat.registry")
local public = require("luafat.public")

---------------
--  PRIVATE  --
---------------

local KickTable = {private = true}
KickTable.__index = KickTable

function KickTable.new(kicks)
    local self = setmetatable({
        kicks = kicks -- Store the raw kick offsets and shape transitions
    }, KickTable)
    self.public = public.createPublic(self)
    return self
end

return KickTable
