--[[
HOW TO USE:
foo, bar = debounce(foo, baz, dt, 2, 3)

baz             -- Truey once baz becomes truey, 3 seconds in, and evey 2 seconds after that
baz == "press"  -- Truey once when baz becomes active; Debounce
baz == "repeat" -- Truey once after 3 seconds, then once every two seconds
baz == false    -- Truey when baz is active, but there is no "repeat" or "press"
baz ~= nil      -- Truey when baz is truey
not baz         -- Truey when baz is falsey
--]]

-- See script for an example.
-- Returns the new value of the timer (number or false (false means not tracking; start over next call)), and the result ("start", "repeat", false (waiting for next repeat), and nil (not active))
local function debounce(timer, isActive, dt, repeatDelay, initialRepeatDelay)
    if not isActive then -- Isn't pressed
        return false, nil -- false instead of nil to maintain table shapes, so you're not constantly creating and destroying keys by using this function

    elseif type(timer) ~= "number" then -- Just began (timer was nil or false)
        return initialRepeatDelay or repeatDelay or math.huge, "press"

    else -- Was active step, too
        timer = timer - (dt or 0)
        if timer <= 0 then
            timer = timer + (repeatDelay or math.huge)
            return timer, "repeat"
        else
            return timer, false
        end
    end
end

return debounce