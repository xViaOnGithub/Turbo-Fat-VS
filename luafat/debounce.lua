-- TODO: Make this part of a utils script?

-- Examples
-- Only count initial press: foo, fooPress = debounce(foo, fooButton)
-- Count initial press, and one repeat after 1 second: bar, barPress = debounce(bar, barButton, dt, 1)
-- Count initial press, and one repeat after 1 second, and another repeat every 0.5 seconds: bar, barPress = debounce(bar, barButton, dt, 1, 0.5)



-- Returns the new timer (number or false), and whether to treat it as a press ("press", "repeat", or nil)
-- A timer of false means it was not pressed last step
local function debounce(timer, isActive, dt, repeatDelay, initialRepeatDelay)
    if not isActive then -- Isn't pressed
        return false, nil -- false instead of nil to maintain table shapes, so you're not constantly creating and destroying keys in the object by running this function

    elseif type(timer) ~= "number" then -- Just began (timer was nil or false)
        return initialRepeatDelay or repeatDelay or math.huge, "press"

    else -- Was held last step, too
        timer = timer - (dt or 0)
        if timer <= 0 then
            timer = repeatDelay or math.huge
            return timer, "repeat"
        else
            return timer, nil
        end
    end
end

return debounce