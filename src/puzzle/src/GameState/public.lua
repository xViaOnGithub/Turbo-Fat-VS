local public = require("src.puzzle.src.utils.bridge") -- TODO: Needs a better name or to change for it works

local PublicGameState = {}
PublicGameState.__index = PublicGameState


-- == CALLBACKS ==

-- The function entered should have two args, first is set to the row index, second is set to a function that can be used in a for loop to iterate (and count!) each cell to get it's CellGroup's public table
-- Example: Public:onRowClear(function(row, eachRowCell) ... end)
function PublicGameState:onRowClear(functionToRun)
    local private = public.getPrivate(self)

    -- Make sure a function was given
    if type(functionToRun) == "function" then
        private:newRowClearCallback(functionToRun)
    else
        error( "Expected function, got " .. type(functionToRun), 2)
    end
end


-- Example: Public:onTopOut(function() ... end)
function PublicGameState:onTopOut(functionToRun)
    local private = public.getPrivate(self)

    -- Make sure a function was given
    if type(functionToRun) == "function" then
        private:newTopOutCallback(functionToRun)
    else
        error( "Expected function, got " .. type(functionToRun), 2)
    end
end


-- ==

function PublicGameState:step(dt, inputs)
    local private = public.getPrivate(self)
    private:step(dt, inputs)
end


-- For rendering
-- TODO: Needs better name
-- TODO: Should the logic of this be moved to the private GameState...?
function PublicGameState:getActivePiece()
    local private = public.getPrivate(self)
    local piece = private.activePiece

    if piece then
        return true, piece:getDataForRendering(private.config)
    else
        return false
    end
end

-- Use in a for loop
-- Index, piece type, what # piece it is, what # bag it is
-- TODO: Should the logic of this be moved to the private GameState...?
function PublicGameState:eachBagItem()
    local private = public.getPrivate(self)
    local bag = private.bag
    local i = 0
    return function()
        i = i + 1
        if i <= #bag then
            local bagEntry = bag[i]

            return i, bagEntry.pieceType.public, bagEntry.pieceCounter, bagEntry.bagCounter
        end
    end
end

-- For use in for loop
-- TODO: Return CellGroup's public tables
-- A wrapper for Playfield:eachCell() that is safe to expose outside the module
-- Returns column, row, is empty?, is garbage?, flavors (array), up neighbor, down neighbor, left neighbor, right neighbor
function PublicGameState:eachPlayfieldCell()
    local private = public.getPrivate(self)
    local playfield = private.playfield

    local nextCell = playfield:eachCell(true)

    return function() -- TODO: With some adjustments, this can probably just return a modified playfield:eachCell(true)
        local column, row, cell, up, down, left, right = nextCell()

        local cellPublic = cell and cell.public

        return column, row, cellPublic, up, down, left, right
    end
end

function PublicGameState:getCombo()
    local private = public.getPrivate(self)
    return private.combo, private.comboMovesLeft
end

return PublicGameState