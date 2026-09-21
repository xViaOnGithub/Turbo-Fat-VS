-- Reminder: try searching for TODO, PARTIRY, WIP, PLACEHOLDER, and FIXME

-- TODO: Description and credits (and maybe license too? if that's allowed. might need to be at the end of the file or its own section so its clear where)
-- For now, here's a link the original game's GitHub repository: https://github.com/Poobslag/turbofat

local bridge = require("src.puzzle.src.utils.bridge")

-- Factory functions TODO MOVE TO ITS OWN FILE?
local newGameState = require("src.puzzle.src.GameState.factory")
local newPieceType = require("src.puzzle.src.PieceType.factory")
local newKickTable = require("src.puzzle.src.KickTable.factory")
local newFlavor = require("src.puzzle.src.Flavor.factory")

local M = {}


-- Returns a new game object.
-- TODO: Defaults to fall back on
-- TODO: Validation
function M.newGame(pieceTypes, config)
    local privatePieceTypes = {}
    for k,v in pairs(pieceTypes) do
        privatePieceTypes[k] = bridge.getPrivate(v)
    end

    local _, public = newGameState(privatePieceTypes, config)
    return public
end

-- Returns a new piece type object.
-- TODO: /!\ THIS FUNCTION DIRECTLY IMPORTS WHATEVER IT IS GIVEN WITH NO FILTERING OR COPYING
-- TODO: Validation
function M.newPiece(shape, kickTable, flavor)
    local _, public = newPieceType(shape, bridge.getPrivate(kickTable), bridge.getPrivate(flavor)) -- TODO: Should this really be parsing the PieceType directly?
    return public
end


-- Returns a new kick table object.
-- TODO: /!\ THIS FUNCTION DIRECTLY IMPORTS WHATEVER TABLE IT IS GIVEN WITH NO FILTERING OR COPYING 
-- TODO: Validation
function M.newKickTable(kicks)
    if type(kicks) ~= "table" then
        error("bad argument #1: Expected table, got " .. type(kicks), 2)
    elseif #kicks == 0 then
        error("bad argument #1: Table is empty", 2)
    end
    local _, public = newKickTable(kicks)
    return public
end


-- Returns a new flavor object
function M.newFlavor()
    local _, public = newFlavor()
    return public
end


return M