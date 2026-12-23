---@class network_Client_sendHandler
---@field queue string[]
---@field connection TCPSocketClient
local T = {}
T.__index = T


---@param connection TCPSocketClient
---@return network_Client_sendHandler
function T.new(connection)
    return setmetatable({
        queue = {},
        connection = assert(connection),
    }, T)
end


-- TODO: Rewrite, expect a string array; enforce it in Client:send()
function T:queueMessage(...)
    local params = {...}
    -- TODO Errors to return
    -- Error if a empty message is sent
    if #... == 0 then
        error("No parameters sent!", 2)
    end

    for _,v in ipairs(params) do
        local param = tostring(v)

        -- Error if param is "_END"
        if param == "_END" then
            error("Cannot send reserved string \"_END\"!", 2)
        end
        table.insert(self.queue, param .. "\n")
    end

    table.insert(self.queue, "_END\n")
end


function T:get()
    local rtrn
    rtrn, self.queue = self.queue, {}
    return rtrn
end


return T