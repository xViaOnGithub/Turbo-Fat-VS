-- Reminder: try searching for TODO, PARTIRY, WIP, PLACEHOLDER, and FIXME

-- TODO: Description and credits (and maybe license too? if that's allowed. might need to be at the end of the file or its own section so its clear where)
-- For now, here's a link the original game's GitHub repository: https://github.com/Poobslag/turbofat

local public = require("luafat.src.utils.bridge")

local GameStateFactory = require("luafat.src.GameState.factory")
local PieceType = require("luafat.src.PieceType.init")
local KickTable = require("luafat.src.KickTable.init")
local Flavor = require("luafat.src.Flavor.init")

local M = {}



-------- object type validation

local function isValid(instance, class)
    return instance and getmetatable(public.getPrivate(instance)) == class
end


-------- object creation

-- Returns a new game object.
-- TODO: Default PieceType to fall back on
function M.newGame(pieceTypes, config)
    --[[
    TODO: RE-PURPOSE THIS INTO VALIDATION FOR PieceType.new() or M.newPiece()
    -- Make sure piece is structured validly
    -- TODO: Clean up error messages, store some of these strings to save memory, make this it's own function...
    if type(piece) ~= "table" then
        error("piece: Expected table, got " .. type(piece))
    elseif type(piece.shapes) ~= "table" then
        error("piece.shapes: Expected table, got " .. type(piece.shapes))
    elseif #piece.shapes == 0 then
        error("piece.shapes is empty!")
    else
        for si, sv in pairs(piece.shapes) do
            if type(sv) ~= "table" then
                error("Shape #" .. tostring(si) .. "] of piece is not a table!")
            else
                for rk, rv in pairs(sv) do
                    if type(rv) ~= "table" then -- Row of shape
                        error("Row with key " .. tostring(rk) .. " of shape #" .. tostring(si) .. "] piece is not a table!")
                    end
                    for ck, unit in pairs(rv) do
                        if unit ~= true and unit ~= nil then -- Unit of row
                            error("Expected unit at row with key " .. tostring(rk) .. " and column of key " .. ck .. " of shape #" .. tostring(si) .. "] to be true or nil, got " .. tostring(unit))
                        end
                    end
                end
            end
        end
    end
    --]]

    --[[
    if not isValid(pieceType, PieceType) then
        error("bad argument #1: Expected a PieceType, got " .. type(pieceType), 2)
    end
    ]]

    -- TODO: Completely missing any validation
    local privatePieceTypes = {}
    for k,v in pairs(pieceTypes) do
        privatePieceTypes[k] = public.getPrivate(v)
    end

    -- error(getmetatable(public.getPrivate(pieceTypes.J)) == PieceType)

    -- error(public.getPrivate(pieceTypes.J).flavor)
    -- error(privatePieceTypes["J"].flavor)

    -- error(getmetatable(privatePieceTypes["J"]).getUnits ~= nil)
    local gameStatePrivate, gameStatePublic = GameStateFactory(privatePieceTypes, config)
    return gameStatePublic--GameState.new(privatePieceTypes, config).public -- TODO: Should this really be parsing GameState directly? 
end

-- TODO: /!\ THIS FUNCTION DIRECTLY IMPORTS WHATEVER IT IS GIVEN WITH NO FILTERING OR COPYING
function M.newPiece(shape, kickTable, flavor)
    -- TODO Adapt the old validation from above to this function for validation

    -- TODO: Improve/standardize this basic type check
    if type(shape) ~= "table" then
        error("bad argument #1: Expected table, got " .. type(shape), 2)
    elseif #shape == 0 then
        error("bad argument #1: Table is empty", 2)
    end

    -- Only validate kickTable argument if present; Not having one is allowed.
    if kickTable and ( not isValid(kickTable, KickTable) ) then
        error("bad argument #2: Expected a KickTable, got " .. type(kickTable), 2)
    end

    if flavor and not isValid(flavor, Flavor) then
        error("bad argument #3: Expected a Flavor, got " .. type(flavor), 2)
    end

    return PieceType.new(shape, public.getPrivate(kickTable), public.getPrivate(flavor)).public -- TODO: Should this really be parsing the PieceType directly?
end

-- TODO: /!\ THIS FUNCTION DIRECTLY IMPORTS WHATEVER TABLE IT IS GIVEN WITH NO FILTERING OR COPYING 
function M.newKickTable(kicks)
    -- TODO: Improve/standardize this basic type check
    if type(kicks) ~= "table" then
        error("bad argument #1: Expected table, got " .. type(kicks), 2)
    elseif #kicks == 0 then
        error("bad argument #1: Table is empty", 2)
    end

    -- TODO: Validate kicks

    return KickTable.new(kicks).public -- TODO: Should this really be parsing the KickTable directly? 
end

function M.newFlavor(garbage)
    if type(garbage) ~= "boolean" and garbage ~= nil then
        error("bad argument #1: Expected boolean or nil, got " .. type(garbage), 2)
    end
    return Flavor.new(garbage).public -- TODO: Should this really be parsing the Flavor directly? 
end

return M