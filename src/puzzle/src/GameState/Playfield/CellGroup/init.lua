local CellGroup = {
    flavors = {},
    garbage = false,
    broken = false,
    canBeBroken = true
}
CellGroup.__index = CellGroup

function CellGroup:markBroken()
    -- TODO: Is canBeBroken actually necessary? Should it be removed for the sake of simplicity?
    if self.canBeBroken then
        self.broken = true
    end
end

function CellGroup:isBroken()
    return self.broken
end

function CellGroup:isGarbage()
    return self.garbage
end

return CellGroup