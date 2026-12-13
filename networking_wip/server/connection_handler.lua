local socket = require("socket")
local Server = require("Server")

------------------------
-- Returned Functions --
------------------------
local T = {}

-- TODO: Replace with a factory for Server objects
-- TODO: Param syntax comments
function T.initServer(address, port, maxClients, timeoutSeconds)
    return Server.new(address, port, maxClients, timeoutSeconds)
end

return T