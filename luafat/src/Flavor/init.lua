local public = require("luafat.src.utils.bridge")

---------------
--  PRIVATE  --
---------------

local Flavor = {}
Flavor.__index = Flavor

function Flavor.new(garbage)
    local self = setmetatable({
        garbage = garbage -- true is garbage, false is not garbage but can become garbage if broken, nil is not garbade and cannot become garbage
    }, Flavor)
    self.public = public.createPublic(self)
    return self
end

return Flavor