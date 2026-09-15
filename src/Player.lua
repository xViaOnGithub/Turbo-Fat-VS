-- Player class
-- Holds it's own puzzle gamestate and controls

local LuaFat = require("luafat.init")
-- Data
local pieces = require("piece_data")


local Player = {}
Player.__index = Player


function Player.new()
    local self = setmetatable({
        game = LuaFat.newGame(pieces),
        clearedRows = 0,

        playfieldCanvas = love.graphics.newCanvas()
    }, Player)

    self.game:onRowClear(function(rowIndex, eachRowCell)
        self.clearedRows = self.clearedRows + 1
        print("Cleared row " .. rowIndex)

        local uniqueCells = {}
        local boxes = 0
        for ck, cell in eachRowCell do
            if not uniqueCells[cell] then
                uniqueCells[cell] = true

                -- Award bones lines from clearing rows with boxes in them (PLACEHOLDER for something like Turbo Fat's Starseeds)
                local flavorCount = #cell:getFlavors()
                if flavorCount > 1 then -- Is a box
                    self.clearedRows = self.clearedRows + flavorCount
                    print(flavorCount .. " bonus lines from box!")
                end
            end

            if cell:isGarbage() then
                print("cleared garbage at c" .. ck .. " r" .. rowIndex)
            end
        end

        print(boxes .. " boxes found in row!")
    end)

    self.game:onTopOut(function()
        print("Topped out! Oh no!")
    end)

    return self
end

-- TODO: Customizable inputs
function Player:update(dt, inputs)
    self.game:step(dt, {
            left = love.keyboard.isDown("a"),
            right = love.keyboard.isDown("d"),
            rotate = love.keyboard.isDown("e"),
            rotateReverse = love.keyboard.isDown("q"),
            rotateFlip = love.keyboard.isDown("f"),
            softDrop = love.keyboard.isDown("s"),
            instantDrop = love.keyboard.isDown("x"),
            lock = love.keyboard.isDown("w")
        })
end






-- TODO: All of this flavor color stuff is a PLACEHOLDER for flavor objects that will be assigned color metadata outside of the LuaFat module
local fallbackColor = {1, 0, 1}  -- Magenta
local flavorColors = setmetatable(
    {
        -- Reserved
        garbage = {1, 0, 1}, -- Deep Purple (PLACEHOLDER)
        box = {0.9, 1, 0.9}, -- Light Green (PLACEHOLDER)

        strawberry = {1, 0.5, 0.5}, -- Pink
        chocolate = {0.5, 0.25, 0}, -- Brown
        cream = {1, 1, 1}, -- White
        bread = {1, 0.5, 0} -- Orange
    },
    {
        __index = function() return fallbackColor end
    })
-- TODO: Test if this is safe with no flavor given
local function setColorFromFlavor(flavor, factor, alpha)
    factor = factor or 1
    local color = flavorColors[flavor]
    love.graphics.setColor(
        color[1] * factor,
        color[2] * factor,
        color[3] * factor,
        alpha or 1
    )
end

-- TODO: What is a cleaner way to do neighbors?
local function drawCell(cell, x, y, w, h, upNeighbor,downNeighbor,leftNeighbor,rightNeighbor)
    -- Draw blank cells with a backround color
    -- TODO: Should blank cells even be drawn?
    if not cell then
        love.graphics.setColor(0.5, 0.5, 0.5) -- Gray
        love.graphics.rectangle("fill", x, y, w, h)
        return
    end

    -- Determine cell color
    local flavors = cell and cell:getFlavors()

    if cell:isGarbage() then
        setColorFromFlavor("garbage")
    elseif #flavors > 1 then -- Box
        -- TODO: Color box based on what colors are inside, somehow?
        setColorFromFlavor("box")
    elseif #flavors == 1 then
        setColorFromFlavor(flavors[1])
    else
        -- No flavor, use default fallback color
        setColorFromFlavor()
    end

    love.graphics.rectangle("fill", x, y, w, h)

    -- Draw lines connecting neighbors from same piece
    love.graphics.setColor(0, 0, 0) -- Black
    love.graphics.setLineWidth(5)

    -- Draw neighbors
    -- TODO: Maybe write some sort of "draw a polygon with borders between these points" function? That would probably be useful for creatures later on, too.  Also check if LOVE2d already has that
    if not upNeighbor    then love.graphics.line(x,   y,   x+w, y  ) end
    if not downNeighbor  then love.graphics.line(x,   y+h, x+w, y+h) end
    if not leftNeighbor  then love.graphics.line(x,   y,   x,   y+h) end
    if not rightNeighbor then love.graphics.line(x+w, y,   x+w, y+h) end
end


function Player:draw(x, y, scaleX, scaleY)
    local game = self.game

    local pieceExists, pieceUnits, pieceLockTimer, pieceMaxFallDistance, pieceSquishDropDistance, pieceFlavor, piecePreSpawnTimer, pieceObstructed = game:getActivePiece() -- TODO: Would foo = {functionWithMultipleReturnValues()} work?

    -- Playfield Canvas
    -- TODO: Is there a way to only update this when the playfield changes?
    self.playfieldCanvas:renderTo(function()
        love.graphics.clear()
        for c,r,cell,upNeighbor,downNeighbor,leftNeighbor,rightNeighbor in game:eachPlayfieldCell() do
            drawCell(cell, (c - 1) * scaleX, (r - 1) * scaleY, scaleX, scaleY, upNeighbor,downNeighbor,leftNeighbor,rightNeighbor)
        end
    end)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(self.playfieldCanvas, x, y)


    -- Player Piece
    if pieceExists then
        -- Draw player piece
        for _,v in pairs(pieceUnits) do
            local unitX = ( (v.column - 1) * scaleX ) + x
            local unitY = ( (v.row - 1) * scaleY ) + y
            if pieceObstructed and piecePreSpawnTimer > 0 then -- About to top out
                love.graphics.setColor(1, 0, 0, 0.5)
                love.graphics.rectangle("fill", unitX, unitY, scaleX, scaleY) -- TODO: Replace with Xs made from two lines
            else
                setColorFromFlavor(pieceFlavor, 1 - pieceLockTimer, piecePreSpawnTimer)

                love.graphics.rectangle("fill", unitX, unitY, scaleX, scaleY) -- TODO: Make the cell position code from grid rendering a function and reuse it to simplify this

                -- GHOST PIECES

                -- Instant drop preview
                if pieceMaxFallDistance > 0 then -- TODO: Would it be faster to check this once and set a flag?
                    setColorFromFlavor(pieceFlavor, 1, 0.5)
                    love.graphics.rectangle("fill", unitX, unitY + (pieceMaxFallDistance*scaleY), scaleX, scaleY)
                end

                -- Squish drop preview
                if pieceSquishDropDistance > 0 and pieceSquishDropDistance > pieceMaxFallDistance then -- TODO: Would it be faster to check this once and set a flag?
                    setColorFromFlavor(pieceFlavor, 1, 0.25)
                    love.graphics.rectangle("fill", unitX, unitY + (pieceSquishDropDistance*scaleY), scaleX, scaleY)
                end
            end
        end
    end

    ------------- Bag

    -- Next 9 pieces
    for i,pieceType,_,bagCounter in game:eachBagItem() do
        if i > 9 then break end

        -- Backround, color is based on counter
        if bagCounter % 2 == 0 then
            love.graphics.setColor(0.4, 0.4, 0.4)
        else
            love.graphics.setColor(0.5, 0.5, 0.5)
        end
        love.graphics.rectangle("fill", x + 200, y + ( 2 * (i-1) * scaleY), 2 * scaleX, 2 * scaleY)

        setColorFromFlavor(pieceType:getFlavor())

        for c,r in pieceType:eachUnitInShape() do
            love.graphics.rectangle("fill", ( ((c - 1)) * scaleX * 0.5 ) + x + 200, ( (r - 1 + ((i-1)*4)) * scaleY * 0.5 ) + y, scaleX * 0.5, scaleY * 0.5)
        end
    end
end



return Player