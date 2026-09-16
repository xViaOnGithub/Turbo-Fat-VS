local public = require("luafat.public")
---
local PublicCellGroup = {}
PublicCellGroup.__index = PublicCellGroup

-- Returns an array of every flavor's public table
function PublicCellGroup:getFlavors()
    local safeFlavors = {}
    for _,v in ipairs(public.getPrivate(self).flavors) do
        -- table.insert(public.getPrivate(safeFlavors), v)
        table.insert(safeFlavors, v) -- TODO Expose public table, not private one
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