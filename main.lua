-- Modules
local LuaFat = require("luafat.init")
local Touchcontrols = require("touch_controls")
-- Data
local pieces = require("piece_data") -- TODO: all the pieces and kick tables, also change name to reflect that it has kick tables

local controls, players



function love.load()
    players = {}
    for i = 1, 2 do
        local newPlayer = {
            game = LuaFat.newGame(pieces),
            clearedRows = 0
        }

        newPlayer.game:onRowClear(function(rowIndex, eachRowCell)
            newPlayer.clearedRows = newPlayer.clearedRows + 1
            print("Cleared row " .. rowIndex)

            local uniqueCells = {}
            local boxes = 0
            for ck, cell in eachRowCell do
                if not uniqueCells[cell] then
                    uniqueCells[cell] = true

                    -- Award bones lines from clearing rows with boxes in them (PLACEHOLDER for something like Turbo Fat's Starseeds)
                    local flavorCount = #cell:getFlavors()
                    if flavorCount > 1 then -- Is a box
                        newPlayer.clearedRows = newPlayer.clearedRows + flavorCount
                        print(flavorCount .. " bonus lines from box!")
                    end
                end

                if cell:isGarbage() then
                    print("cleared garbage at c" .. ck .. " r" .. rowIndex)
                end
            end

            print(boxes .. " boxes found in row!")
        end)

        newPlayer.game:onTopOut(function()
            print("Topped out! Oh no!")
        end)

        table.insert(players, newPlayer)
    end

    controls = {
        left = Touchcontrols.newButton(0, 1, 25, -75, 50),
        right = Touchcontrols.newButton(0, 1, 125, -75, 50),
        down = Touchcontrols.newButton(0, 1, 75, -25, 50),
        up = Touchcontrols.newButton(0, 1, 75, -125, 50),

        rotate        = Touchcontrols.newButton(1, 1, -75, -75,  50),
        reverseRotate = Touchcontrols.newButton(1, 1, -25, -125, 50),
        flipRotate    = Touchcontrols.newButton(1, 1, -75, -125, 50)
    }
end



function love.update(dt)
    players[1].game:step(dt, {
            --[[
            left = controls.left:isPressed(),
            right = controls.right:isPressed(),
            rotate = controls.rotate:isPressed(),
            rotateReverse = controls.reverseRotate:isPressed(),
            rotateFlip = controls.flipRotate:isPressed(),
            -- instantDrop = controls.down:isPressed(),
            softDrop = controls.down:isPressed(),
            lock = controls.up:isPressed()
            --]]
            left = love.keyboard.isDown("a"),
            right = love.keyboard.isDown("d"),
            rotate = love.keyboard.isDown("e"),
            rotateReverse = love.keyboard.isDown("q"),
            rotateFlip = love.keyboard.isDown("f"),
            softDrop = love.keyboard.isDown("s"),
            instantDrop = love.keyboard.isDown("x"),
            lock = love.keyboard.isDown("w")
        })
    players[2].game:step(dt, {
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

-- TODO: This function should not read any data from the game object directly. Everything needed for rendering should be provided by a function of the game object dedicated to handing off data for rendering.
local function drawGame(game, x, y, scaleX, scaleY)
    local pieceExists, pieceUnits, pieceLockTimer, pieceMaxFallDistance, pieceSquishDropDistance, pieceFlavor, piecePreSpawnTimer, pieceObstructed = game:getActivePiece() -- TODO: Would foo = {functionWithMultipleReturnValues()} work?

    ------------- Grid
    for c,r,cell,upNeighbor,downNeighbor,leftNeighbor,rightNeighbor in game:eachPlayfieldCell() do
        -- Determine cell color
        if cell then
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
        else
            -- Backround color
            love.graphics.setColor(0.5, 0.5, 0.5) -- Gray
        end

        local cellCornerX = (c - 1) * scaleX + x
        local cellCornerY = (r - 1) * scaleY + y

        love.graphics.rectangle("fill", cellCornerX, cellCornerY, scaleX, scaleY)

        -- Draw lines connecting neighbors from same piece
        if cell then
            love.graphics.setColor(0, 0, 0) -- Black
            love.graphics.setLineWidth(5)

            -- TODO: Maybe write some sort of "draw a polygon with borders between these points" function? That would probably be useful for creatures later on, too.  Also check if LOVE2d already has that
            if not upNeighbor then
                love.graphics.line(cellCornerX, cellCornerY, cellCornerX + scaleX, cellCornerY)
            end
            if not downNeighbor then
                love.graphics.line(cellCornerX, cellCornerY + scaleY, cellCornerX + scaleX, cellCornerY + scaleY)
            end
            if not leftNeighbor then
                love.graphics.line(cellCornerX, cellCornerY, cellCornerX, cellCornerY + scaleY)
            end
            if not rightNeighbor then
                love.graphics.line(cellCornerX + scaleX, cellCornerY, cellCornerX + scaleX, cellCornerY + scaleY)
            end
        end
    end


    ------------- Player Piece

    if pieceExists then
        -- Draw player piece
        for _,v in pairs(pieceUnits) do
            if pieceObstructed and piecePreSpawnTimer > 0 then -- About to top out
                love.graphics.setColor(1, 0, 0, 0.5)
                love.graphics.rectangle("fill", ( (v.column - 1) * scaleX ) + x, ( (v.row - 1) * scaleY ) + y, scaleX, scaleY) -- TODO: Replace with Xs made from two lines
            else
                setColorFromFlavor(pieceFlavor, 1 - pieceLockTimer, piecePreSpawnTimer)

                love.graphics.rectangle("fill", ( (v.column - 1) * scaleX ) + x, ( (v.row - 1) * scaleY ) + y, scaleX, scaleY) -- TODO: Make the cell position code from grid rendering a function and reuse it to simplify this

                -- GHOST PIECES

                -- Instant drop preview
                if pieceMaxFallDistance > 0 then -- TODO: Would it be faster to check this once and set a flag?
                    setColorFromFlavor(pieceFlavor, 1, 0.5)
                    love.graphics.rectangle("fill", ( (v.column - 1) * scaleX ) + x, ( (v.row - 1 + pieceMaxFallDistance) * scaleY ) + y, scaleX, scaleY)
                end

                -- Squish drop preview
                if pieceSquishDropDistance > 0 and pieceSquishDropDistance > pieceMaxFallDistance then -- TODO: Would it be faster to check this once and set a flag?
                    setColorFromFlavor(pieceFlavor, 1, 0.25)
                    love.graphics.rectangle("fill", ( (v.column - 1) * scaleX ) + x, ( (v.row - 1 + pieceSquishDropDistance) * scaleY ) + y, scaleX, scaleY)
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


function love.draw()
    for i, v in pairs(players) do
        drawGame(v.game, (i-1)*300, 0, 20, 17)

        -- Cleared row counter
        love.graphics.setColor(1, 1, 1) -- White
        love.graphics.print("Lines cleared: " .. tostring(v.clearedRows), 600, 10)
    end

    -- FPS Meter
    love.graphics.setColor(1, 0, 0)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", 600, 30, (1 / 60) * 2000, 40) -- 60 fps line
    love.graphics.setColor(1, 1, 1)
    love.graphics.rectangle("fill", 600, 30, love.timer.getDelta() * 2000, 40)
    love.graphics.print("FPS: " .. love.timer.getFPS(), 600, 25)

    -- Draw touch buttons
    for _, v in pairs(controls) do
        v:draw()
    end
end