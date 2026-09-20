local bridge = require("src.puzzle.src.utils.bridge")

local privateMeta = require("src.puzzle.src.PieceType.init")
local publicMeta = require("src.puzzle.src.PieceType.public")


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


local function newPrivate(shape, kickTable, flavor)
    return setmetatable({
        shapes = generateRotations(shape),
        kickTable = kickTable,
        flavor = flavor
    }, privateMeta)
end

return function(shape, kickTable, flavor)
    local private = newPrivate(shape, kickTable, flavor)
    local public = bridge.createPublic(private, publicMeta)
    private.public = public
    return private, public
end