local registry = require("luafat.registry")

-----------------------
--  HELPER FUNCTIONS --
-----------------------

-- Workaround for table.maxn being removed in Lua 5.2
-- TODO: Should this go in a utils script?
local function greatestTableIndex(t)
    local max = 0
    for k in pairs(t) do
        if type(k) == "number" and k > max then max = k end
    end
    return max
end

-- TODO: Put in a utils file with debounce? maybe this could be make into a generic "rotateSquareCoordinates" function?
-- Helper function to rotate a grid around a square bounding box
local function generateRotations(shape)
    -- 1. Find the maximum dimension to treat the shape as a square N x N grid
    local maxDim = greatestTableIndex(shape)
    for _, row in pairs(shape) do
        local colMax = greatestTableIndex(row)
        if colMax > maxDim then
            maxDim = colMax
        end
    end

    local rotations = { {}, {}, {}, {} }

    -- 2. Map coordinates using maxDim for both dimensions
    for rk, rv in pairs(shape) do
        for ck, cv in pairs(rv) do
            if cv then
                -- 0° (Original)
                rotations[1][rk] = rotations[1][rk] or {}
                rotations[1][rk][ck] = true

                -- 90° Clockwise
                local r90, c90 = ck, maxDim - rk + 1
                rotations[2][r90] = rotations[2][r90] or {}
                rotations[2][r90][c90] = true

                -- 180°
                local r180, c180 = maxDim - rk + 1, maxDim - ck + 1
                rotations[3][r180] = rotations[3][r180] or {}
                rotations[3][r180][c180] = true

                -- 270° Clockwise
                local r270, c270 = maxDim - ck + 1, rk
                rotations[4][r270] = rotations[4][r270] or {}
                rotations[4][r270][c270] = true
            end
        end
    end

    return rotations
end


---------------
--  PRIVATE  --
---------------

local Private = {}
Private.__index = Private


function Private.new(shape, kickTable)
    return setmetatable({
        shapes = generateRotations(shape),
        kickTable = kickTable
    }, Private)
end

-- Create an array of column/row pairs of every unit of a given shape index.
-- position defaults to 1, 1
-- TODO: Would it be better to pre-generate these on creation?
-- TODO: Error if invalid shape index
function Private:getUnits(shapeIndex, columnPosition, rowPosition)
    local units = {}

    local co = (columnPosition or 1) - 1
    local ro = (rowPosition or 1) - 1

    for rk, rv in pairs(self.shapes[shapeIndex]) do
        for ck, _ in pairs(rv) do
            -- Create a pairing for each unit, regardless of it's truthiness. 
            table.insert(units, {
                column = ck + co,
                row    = rk + ro
            })
        end
    end

    return units
end



--------------
--  PUBLIC  --
--------------

local PieceType = {}
PieceType.__index = PieceType


-- TODO: Make sure having no kick table is a valid input (for no kicks, like a square piece)
-- NOTE: when generating rotations, it treats the shape as a square with the width of the longer side. (Like a 2x3 will be treated as a 3x3 with a blank column to the right)
function PieceType.new(shape, kickTable)
    local self = setmetatable({}, PieceType)

    registry[self] = Private.new(shape, kickTable)

    return self
end

return PieceType