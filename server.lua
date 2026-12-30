local server = require("src.GameServer").new(...)

local lastClock
--- Returns how much time has passed since this function has last been ran
--- @return number
local function getDt()
    local clock = os.clock()
    local dt = (lastClock and (clock - lastClock)) or 0
    lastClock = clock
    return dt
end

while true do
    local dt = getDt()
    server:update(dt)
end