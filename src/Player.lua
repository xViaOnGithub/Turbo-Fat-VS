-- Player class
-- Holds it's own puzzle gamestate and controls

local socket = require("socket")

local LuaFat = require("lib.luafat")
local network = require("lib.network")
-- Data
local pieceData = require("piece_data")





local Player = {}
Player.__index = Player


local PLACES_ALLOWED_BEFORE_COMBO_ENDS = 2
local PING_FREQUENCY = 5 ---@type number How long to wait between sending a ping message to the server to kee pthe connection alive



function Player.new(keybinds)
    local self = setmetatable({
        game = LuaFat.newGame(pieceData.pieceTypes),
        hp = 50,

        keybinds = keybinds or {},

        -- Combo
        combo = 0,
        comboMovesLeft = 0,

        canvas = love.graphics.newCanvas(), -- Treated as 400x600
        playfieldCanvas = love.graphics.newCanvas(),
        activePieceCanvas = love.graphics.newCanvas()
    }, Player)


    --#region Experimental networking stuff
    -- TCP connection to server
    self.connection = assert(network.newClient("connect", "127.0.0.1", 40000))
    self.pingTimer = PING_FREQUENCY

    -- TODO: Use a generic (or maybe a lookup?) function 
    self.connection.onRecieveMessage = function(...)
        local params = {...}
        local functionKey = params[1] -- The first param is used to determine what function to run
        table.remove(params, 1) -- The remaining params are passed into the function

        if functionKey == "garbage" then
            local column = params[1]
            self.game:queueGarbage(tonumber(column))
        end
    end
    --#endregion


    -- TODO: How can the default keybinds and input parser be combined? Should they be?
    -- Maybe it'd just be better to jsut split this into a separate script, and have a factory function that makes both?

    -- Make a table that can be indexed with current inputs (Ex: self:inputs.rotate returns whether the rotate key is pressed)
    self.inputs = setmetatable({}, {
        -- TODO Can more of this be moved to it's own function?
        __index = function(_, k) -- The first argument seems to be the table being indexed, what can I do with this?
            return self.keybinds[k] and love.keyboard.isDown(self.keybinds[k])
        end
    })

    -- TODO: Make a generic function and pass it into here so this same function isnt created again for every Player
    self.game:onPlace(function(eachFullRow, boxMade)
        local opponent = self.opponent
        -- Count how many rows and cells from boxes were cleared
        local rowsCleared = 0
        local boxCellsCleared = 0
        for _, eachCellInRow in eachFullRow() do
            rowsCleared = rowsCleared + 1

            local uniqueCells = {}

            for column, cell in eachCellInRow() do
                if #cell:getFlavors() > 1 then -- Is a box
                    boxCellsCleared = boxCellsCleared + 1

                    -- Send out garbage
                    self.connection:send("garbage", column)
                end

                uniqueCells[cell] = (uniqueCells[cell] or 0) + 1
            end

            for cell,count in pairs(uniqueCells) do
                --[[
                In Turbo Fat, there are two types of Star Seeds: big and small.
                The big ones are worth 10 points each, and small ones are worth 5 points each. Let's assume creature growth uses a similar ratio.

                If a box has all the same flavor, it is a Snack Box and has small Star Seeds.
                If a box has multiple unique flavors, it is a Cale Box and has big Star Seeds.

                Boxes, regardless of type, always have (boxWidth - 2) Star Seeds per row.
                --]]

                -- Get if and what type of box
                local flavors = cell:getFlavors()
                local box
                if #flavors > 1 then -- Box 
                    -- Get every unique flavor in the box
                    local uniqueFlavors = {}
                    for _,v in ipairs(flavors) do
                        uniqueFlavors[v] = true
                    end

                    if #uniqueFlavors > 1 then -- Cake Box
                        box = "cake"
                    else -- Snack Box
                        box = "snack"
                    end
                end


                -- Reduce opponent's hp directly (PLACEHOLDER for a middleman script)
                if box == "cake" then
                    opponent.hp = opponent.hp + ((count-2)*-1)
                elseif box == "snack" then
                    opponent.hp = opponent.hp + ((count-2)*-2)
                end
            end
        end


        -- Combo
        if boxMade or rowsCleared > 0 then
            self.combo = self.combo + rowsCleared
            self.comboMovesLeft = PLACES_ALLOWED_BEFORE_COMBO_ENDS
        elseif self.comboMovesLeft > 1 then
            self.comboMovesLeft = self.comboMovesLeft - 1
        else
            -- Reset combo
            self.combo = 0
            self.comboMovesLeft = 0
        end

        return self.combo == 0 -- Spawn queued garbage if not in a combo
    end)


    -- TODO: Should the function this adds be it's own function in Player?
    self.game:onTopOut(function()
        print("Topped out! Oh no!")
        -- self.tcp:send("top out")

        -- Reset combo
        self.combo = 0
        self.comboMovesLeft = 0
    end)

    return self
end

-- TODO: Customizable inputs
function Player:update(dt)
    self.game:step(dt, self.inputs)
    --[[{
            -- TODO: Use a custom metatable index function to parse controls by checking if the assigned key is pressed
            left = love.keyboard.isDown(self.keybinds.left),
            right = love.keyboard.isDown("d"),
            rotate = love.keyboard.isDown("e"),
            rotateReverse = love.keyboard.isDown("q"),
            rotateFlip = love.keyboard.isDown("f"),
            softDrop = love.keyboard.isDown("s"),
            instantDrop = love.keyboard.isDown("x"),
            lock = love.keyboard.isDown("w")
    })--]]

    --#region Experimental networking stuff

    -- TODO: Change update() to return true when connected so assert can be used
    local disconnected = self.connection:update(dt, 10) -- TODO: Move the timeout (constant 10) to config in Client class
    if disconnected then error("disconnected") end

    -- Keep connection alive with regular pings
    -- TODO: Move this to the Client object, and make it automatic (with two fields, how often to send keepalives and how often they need to be recieved)
    self.pingTimer = self.pingTimer - dt
    if self.pingTimer <= 0 then
        self.connection:send("ping")
        self.pingTimer = PING_FREQUENCY
    end

    --[[
    do
        local message, err = self.tcp:receive()

        if message then
            local fullMessage = self.receiveHandler(message)

            --#region TODO: This part is also used in the only other spot where the recieve handler is used i nthe project (the server). Should this be part of the required script?
            if fullMessage then
                local netFunction = self.networkCallbacks[fullMessage[1] ] -- The first string is the key for the callback
                table.remove(fullMessage, 1) -- The rest of the table is used as parameters

                if netFunction then
                    netFunction(self, unpack(fullMessage))
                end
            end
            --#endregion
        elseif err ~= "timeout" then
            -- TODO: Proper error message and server disconnection handling
            error(err)
        end
    end
    --]]

    --#endregion
end



--#region Draw

-- TODO: All of this flavor color stuff is a PLACEHOLDER for flavor objects that will be assigned color metadata outside of the LuaFat module
local fallbackColor = {1, 0, 1}  -- Magenta
local flavors = pieceData.flavors
local flavorColors = setmetatable(
    {
        -- Reserved
        broken = {0.7, 0.6, 0.5}, -- Brownish Light Gray
        garbage = {1, 0.5, 1}, -- Purple
        box = {0.9, 1, 0.9}, -- Light Green (PLACEHOLDER)

        [flavors.strawberry] = {1, 0.5, 0.5}, -- Pink
        [flavors.chocolate] = {0.5, 0.25, 0}, -- Brown
        [flavors.cream] = {1, 1, 1}, -- White
        [flavors.bread] = {1, 0.5, 0} -- Orange
    },
    {
        __index = function() return fallbackColor end
    })
-- TODO: This is now only called once and only with the flavor arg; Remove function/args?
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
    local cellFlavors = cell and cell:getFlavors()

    if #cellFlavors > 1 then -- Box; Takes higher priorty than broken, so broken boxes still render the same
        -- TODO: Color box based on what colors are inside, somehow?
        setColorFromFlavor("box")
    elseif cell:isBroken() then
        setColorFromFlavor("broken")
    elseif cell:isGarbage() then
        setColorFromFlavor("garbage")
    elseif #cellFlavors == 1 then
        setColorFromFlavor(cellFlavors[1])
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


local function getCellScaleFromPlayfieldSize(game, width, height)
    local maxC, maxR = 0, 0
    for c,r in game:eachPlayfieldCell() do -- TODO: There's gotta be a faster way to do this.
        if c > maxC then maxC = c end
        if r > maxR then maxR = r end
    end
    return width / maxC, height / maxR
end

-- TODO: Shoud this use reset() and then pop()?
local function drawPlayfield(game, cellWidth, cellHeight)
    for c,r,cell,upNeighbor,downNeighbor,leftNeighbor,rightNeighbor in game:eachPlayfieldCell() do
        drawCell(cell,
            (c - 1) * cellWidth,
            (r - 1) * cellHeight,
            cellWidth,
            cellHeight,
            upNeighbor,downNeighbor,leftNeighbor,rightNeighbor)
    end
end


-- TODO Use love.graphics.reset() as needed
-- TODO Only update canvases after each game step
function Player:draw(x, y)
    self.canvas:renderTo(function()
        local game = self.game

        local scaleX, scaleY = getCellScaleFromPlayfieldSize(game, 300, 600)

        -- Playfield Canvas
        -- TODO: Is there a way to only update this when the playfield changes?
        self.playfieldCanvas:renderTo(function()
            drawPlayfield(self.game, scaleX, scaleY)
        end)
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(self.playfieldCanvas)


        -- Active Piece
        -- TODO: use pieceLockTimer and pieceObstructed (TODO UNUSED)
        local pieceExists, pieceColumn, pieceRow, pieceUnits, pieceLockTimer, pieceMaxFallDistance, pieceSquishDropDistance, pieceFlavor, piecePreSpawnTimer, pieceObstructed = game:getActivePiece() -- TODO: Would foo = {functionWithMultipleReturnValues()} work?
        if pieceExists then
            -- Draw player piece to a canvas once, then copy it multiple times for ghost pieces
            self.activePieceCanvas:renderTo(function()
                love.graphics.clear()
                setColorFromFlavor(pieceFlavor)
                for _,v in pairs(pieceUnits) do
                    love.graphics.rectangle("fill",
                        (v.column - 1) * scaleX,
                        (v.row - 1) * scaleY,
                        scaleX, scaleY)
                end
            end)


            -- if pieceObstructed and piecePreSpawnTimer > 0 then -- About to top out

            local pieceHasSpawned = piecePreSpawnTimer == 1

            -- Piece
            if pieceHasSpawned then
                love.graphics.setColor(1-pieceLockTimer, 1-pieceLockTimer, 1-pieceLockTimer--[[, piecePreSpawnTimer]]) -- Darken as piece locks
                love.graphics.draw(self.activePieceCanvas, (pieceColumn - 1) * scaleX, (pieceRow - 1) * scaleY)
            end

            -- Ghost Piece (Instant Drop)
            if pieceMaxFallDistance > 0 or not pieceHasSpawned then
                love.graphics.setColor(1, 1, 1, 0.5)
                love.graphics.draw(self.activePieceCanvas, (pieceColumn - 1) * scaleX, (pieceRow - 1 + pieceMaxFallDistance) * scaleY)
            end

            -- Ghost Piece (Squish Drop)
            if pieceSquishDropDistance > 0 and pieceSquishDropDistance > pieceMaxFallDistance then
                love.graphics.setColor(1, 1, 1, 0.25)
                love.graphics.draw(self.activePieceCanvas, (pieceColumn - 1) * scaleX, (pieceRow - 1 + pieceSquishDropDistance) * scaleY)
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
            love.graphics.rectangle("fill", 300, 2 * (i-1) * scaleY, 2 * scaleX, 2 * scaleY)

            setColorFromFlavor(pieceType:getFlavor())

            for c,r in pieceType:eachUnitInShape() do
                love.graphics.rectangle("fill", ( ((c - 1)) * scaleX * 0.5 ) + 300,(r - 1 + ((i-1)*4)) * scaleY * 0.5, scaleX * 0.5, scaleY * 0.5)
            end
        end

        --------- Hp and Combo text
        love.graphics.setColor(1, 1, 1)
        love.graphics.print("Hp: " .. self.hp .. " | Combo: " .. self.combo .. " (" .. self.comboMovesLeft .. ")")

        --------- HP Bar
        love.graphics.setColor(1, 0, 0)
        love.graphics.rectangle("fill", 350, 0, 50, 600)
        love.graphics.setColor(0, 1, 0)
        love.graphics.rectangle("fill", 350, 0, 50, 600 * (self.hp / 50))

        --------- Garbage counts
        local garbage = game:getGarbage()

        love.graphics.setColor(1,1,1)
        for column, count in pairs(garbage) do
            if count ~= 0 then
                love.graphics.print(count, (column - 0.5) * scaleX, 0.5 * scaleY)
            end
        end
    end)

    love.graphics.reset()
    love.graphics.draw(self.canvas, x, y)
end

--#endregion


return Player