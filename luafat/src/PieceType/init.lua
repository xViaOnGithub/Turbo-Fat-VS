local public = require("luafat.src.utils.bridge")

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
-- Least obvious generated function: (lol)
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


--------------
--  PUBLIC  --
--------------

local PublicPieceType = {}
PublicPieceType.__index = PublicPieceType


-- For use in for loop. Passes column and row
-- `for c,r in PieceType:eachUnitInShape() do`
function PublicPieceType:eachUnitInShape(shapeIndex)
    local private = public.getPrivate(self)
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
    local private = public.getPrivate(self)
    return private.flavor.public
end

---------------
--  PRIVATE  --
---------------

local PieceType = {}
PieceType.__index = PieceType


-- NOTE: when generating rotations, it treats the shape as a square with the width of the longer side. (Like a 2x3 will be treated as a 3x3 with a blank column to the right)
function PieceType.new(shape, kickTable, flavor)
    local self = setmetatable({
            shapes = generateRotations(shape),
            kickTable = kickTable,
            flavor = flavor
    }, PieceType)
    self.public = public.createPublic(self, PublicPieceType)
    return self
end

-- Create an array of column/row pairs of every unit of a given shape index.
-- position defaults to 1, 1
-- TODO: Would it be better to pre-generate these on creation? Note that if it is, the public version of this will need to somehow restrict access or work differently entirely
-- TODO: Error if invalid shape index
function PieceType:getUnits(shapeIndex, columnPosition, rowPosition)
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

-- TODO: Should this skip adding duplicate kicks?
-- TODO: Would it be better to pre-generate these on creation?
function PieceType:getKicks(before, after)
    -- Fallback kicks for no kick table
    if not self.kickTable then
        return {{column=0,row=0}}
    end

    local kicks = {}

    for _, v in pairs(self.kickTable.kicks) do
        local shapeMatch

        -- Check all the valid shape transitions until it finds one that matches, then set a flag
        for _, v2 in pairs(v.shapes) do
            if (v2.before == before) and (v2.after == after) then
                shapeMatch = 1
                break
            elseif v2.reversible and (v2.before == after) and (v2.after == before) then
                shapeMatch = -1
                break
            end
        end

        if shapeMatch then
            -- TODO: An option to disable implied 0,0 kick
            table.insert(kicks, {column=0,row=0}) -- Implied check of current position
            for _, offset in pairs(v.offsets) do
                table.insert(kicks, {
                        column = (offset.column or 0) * shapeMatch,
                        row = (offset.row or 0) * shapeMatch
                })
            end
        end
    end
    return kicks
end

-- TODO Similar to it's public counterpart, combine them?
function PieceType:getFlavor()
    return self.flavor
end


return PieceType