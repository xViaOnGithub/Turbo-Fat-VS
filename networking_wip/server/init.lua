local connection_handler = require("connection_handler")
local config = require("config")

---------------
-- MAIN LOOP --
---------------

local server = connection_handler.initServer(config.SERVER_ADDRESS, config.SERVER_PORT, 3) -- TODO: Replace constant 3 with a new config option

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
    server:update(dt)
end
