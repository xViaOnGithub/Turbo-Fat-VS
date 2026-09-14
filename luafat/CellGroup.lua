local public = require("luafat.public")

local CellGroup = {}
CellGroup.__index = CellGroup

function CellGroup.new(data)
    local self = setmetatable(data, CellGroup)
    self.public = public.createPublic(self)
    return self
end

return CellGroup