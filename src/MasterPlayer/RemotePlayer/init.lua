local MasterPlayer = require("src.MasterPlayer")


---@class RemotePlayer : MasterPlayer
---@field private client network_Client Used for sending out recieved game events to another client's LocalPlayer
local RemotePlayer = setmetatable({
}, {__index = MasterPlayer})
RemotePlayer.__index = RemotePlayer


---@return RemotePlayer
---@param id integer
---@param client network_Client
function RemotePlayer.new(id, client)
    local self = setmetatable({
        id = id,
        client = client,
    }, RemotePlayer)

    return self
end


function RemotePlayer:event(eventName, ...)
    self.client:send("REMOTE PLAYER GAME EVENT", self.id, eventName, ...)
end


return RemotePlayer