local public = require("luafat.public")
---
local PublicCellGroup = {}
PublicCellGroup.__index = PublicCellGroup

function PublicCellGroup:getFlavors()
    local safeFlavors = {}
    for _,v in ipairs(public.getPrivate(self).flavors) do
        table.insert(safeFlavors, v)
    end
    return safeFlavors
end
---
local CellGroup = {
    flavors = {}
}
CellGroup.__index = CellGroup

function CellGroup.new(data)
    local self = setmetatable(data, CellGroup)
    self.public = public.createPublic(self, PublicCellGroup)
    return self
end
---
return CellGroup