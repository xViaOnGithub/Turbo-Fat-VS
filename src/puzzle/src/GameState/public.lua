local public = require("src.puzzle.src.utils.bridge") -- TODO: Needs a better name or to change for it works

local PublicGameState = {}
PublicGameState.__index = PublicGameState


-- == CALLBACKS ==

-- If any callback returns true, it will send the garbage after all place callbacks were ran
-- TODO: Description and full example
function PublicGameState:onPlace(functionToRun)
    local private = public.getPrivate(self)

    -- Make sure a function was given
    if type(functionToRun) == "function" then
        private:newPlaceCallback(functionToRun)
    else
        error( "Expected function, got " .. type(functionToRun), 2)
    end
end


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

function PublicGameState:queueGarbage(column)
    local garbageQueue = public.getPrivate(self).garbageQueue
    garbageQueue[column] = (garbageQueue[column] or 0) + 1
end


---
function PublicGameState:getGarbage()
    local garbageQueue = public.getPrivate(self).garbageQueue
    local output = {}
    for k,v in pairs(garbageQueue) do
        output[k] = v
    end
    return output
end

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