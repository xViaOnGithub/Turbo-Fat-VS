---@class network_Client_timeout
---@field timeout number
---@field refresh number
---@field seen number
local T = {
    timeout = 10,
    refresh = 5,
    seen = 0,
}
T.__index = T


---@return network_Client_timeout
function T.new(timeout, refresh)
    return setmetatable({
        timeout = timeout,
        refresh = refresh,
    }, T)
end


---Updates the seen timer and returns whether a message should be sent to keep the connection alive.
---@param dt number The amount of time that has passed since the last call, in seconds.
---@return nil|true refresh True when a refresh message should be sent
function T:update(dt)
    local oldSeen = self.seen
    self.seen = self.seen + dt
    return self.seen >= self.refresh and oldSeen < self.refresh -- Whether self.seen just reached self.refresh during this call
end


---@return boolean
function T:timedOut()
    return self.seen >= self.timeout
end


function T:reset()
    self.seen = 0
end


return T