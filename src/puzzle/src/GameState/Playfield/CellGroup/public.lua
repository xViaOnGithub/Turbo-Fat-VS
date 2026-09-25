local bridge = require("src.puzzle.src.utils.bridge")

local PublicCellGroup = {}
PublicCellGroup.__index = PublicCellGroup


-- Returns an array of every flavor's public table
function PublicCellGroup:getFlavors()
    local safeFlavors = {}
    for _,v in ipairs(bridge.getPrivate(self).flavors) do
        table.insert(safeFlavors, v.public) -- public Flavor
    end
    return safeFlavors
end


function PublicCellGroup:isBroken()
    return bridge.getPrivate(self):isBroken()
end

function PublicCellGroup:isGarbage()
    return bridge.getPrivate(self):isGarbage()
end


return PublicCellGroup