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
        clearedRows = 0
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

function Player:draw()
end


return Player