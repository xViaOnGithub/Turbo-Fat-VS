local MasterPlayer = require("src.MasterPlayer")


---@class RemotePlayer : MasterPlayer
local RemotePlayer = setmetatable({
}, {__index = MasterPlayer})
RemotePlayer.__index = RemotePlayer


---@return RemotePlayer
function RemotePlayer.new()
    local self = setmetatable({
    }, RemotePlayer)

    return self
end


return RemotePlayer