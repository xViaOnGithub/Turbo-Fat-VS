local bridge = require("src.puzzle.src.utils.bridge")

local PublicPieceType = {}
PublicPieceType.__index = PublicPieceType


-- For use in for loop. Passes column and row
-- `for c,r in PieceType:eachUnitInShape() do`
function PublicPieceType:eachUnitInShape(shapeIndex)
    local private = bridge.getPrivate(self)
    local shapes = private.shapes
    shapeIndex = shapeIndex or 1

    if type(shapeIndex) ~= "number" then
        error("bad arg #1: expected number, got " .. type(shapeIndex), 2)
    elseif not shapes[shapeIndex] then
        error("bad arg #1: no shape at index " .. shapeIndex, 2)
    end

    local shape = private:getUnits(shapeIndex)
    local i = 0

    return function()
        i = i + 1
        local unit = shape[i]
        if unit then
            return unit.column, unit.row
        end
    end
end

function PublicPieceType:getFlavor()
    local private = bridge.getPrivate(self)
    return private.flavor.public
end


return PublicPieceType