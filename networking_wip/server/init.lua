local connection_handler = require("connection_handler")

---------------
-- MAIN LOOP --
---------------

connection_handler.initServer()

--#region Delta time function
local lastClock

--- Returns how much time has passed since this function has last been ran
--- @return number
local function getDt()
    local clock = os.clock()
    local dt = (lastClock and (clock - lastClock)) or 0
    lastClock = clock
    return dt
end
--#endregion

-- TODO: Warning (or callback?) when client hasnt responded in a configurable amount of time
while true do
    local dt = getDt()

    --[[
    -- Print how many clients are connected
    local count = 0
    for _ in Client.eachClient() do
        count = count + 1
    end
    print(count .. " clients connected")
    --]]

    connection_handler.step(dt)
end
