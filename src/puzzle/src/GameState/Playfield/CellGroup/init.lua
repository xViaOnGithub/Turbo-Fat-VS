local CellGroup = {
    flavors = {},
    broken = false,
    canBeBroken = true
}
CellGroup.__index = CellGroup

return CellGroup