local CellGroup = {
    flavors = {},
    garbage = false,
    broken = false,
    canBeBroken = true
}
CellGroup.__index = CellGroup

return CellGroup