local connection_handler = require("connection_handler")

--#region Get configuration from script args
local ADDRESS, PORT, MAX_CLIENTS = ...
ADDRESS = ADDRESS or "*"
PORT = PORT or 0
MAX_CLIENTS = MAX_CLIENTS or 1
--#endregion

local server = connection_handler.initServer(ADDRESS, PORT, MAX_CLIENTS) -- TODO: Replace constant 3 with a new config option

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
