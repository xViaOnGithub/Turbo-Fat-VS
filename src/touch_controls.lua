local M = {}


local Button = {}
Button.__index = Button


function Button:_getSides()
    local x1 = (love.graphics.getWidth() * self.screenX) + self.offsetX - (self.size / 2)
    local y1 = (love.graphics.getHeight() * self.screenY) + self.offsetY - (self.size / 2)

    local x2 = x1 + self.size
    local y2 = y1 + self.size

    if x1 > x2 then
        x1, x2 = x2, x1
    end
    if y1 > y2 then
        y1, y2 = y2, y1
    end

    return x1, y1, x2, y2
end


function Button:draw()
    local x1, y1 = self:_getSides()

    if self:isPressed() then
        love.graphics.setColor(0, 1, 1)
    else
        love.graphics.setColor(0, 1, 0)
    end

    love.graphics.rectangle("fill", x1, y1, self.size, self.size)
end

function Button:isPressed()
    local touched = false
    local x1, y1, x2, y2 = self:_getSides()
    for _, v in pairs(love.touch.getTouches()) do
        local tx, ty = love.touch.getPosition(v)
        if tx >= x1 and tx <= x2 and ty >= y1 and ty <= y2 then
            touched = true
            break
        end
    end
    return touched
end


function M.newButton(screenX, screenY, offsetX, offsetY, size)
    local object = {
        screenX = screenX,
        screenY = screenY,
        offsetX = offsetX,
        offsetY = offsetY,
        size = size
    }
    setmetatable(object, Button)
    return object
end

return M