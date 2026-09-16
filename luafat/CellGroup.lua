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

function PublicCellGroup:isGarbage()
    return public.getPrivate(self).isGarbage
end
---
local CellGroup = {
    flavors = {},
    isGarbage = false
}
CellGroup.__index = CellGroup

function CellGroup.new(flavorsArray)
    local self = setmetatable({
        flavors = {flavorsArray}
    }, CellGroup)
    self.public = public.createPublic(self, PublicCellGroup)
    return self
end

-- TODO: Function to set as garbage
---
return CellGroup