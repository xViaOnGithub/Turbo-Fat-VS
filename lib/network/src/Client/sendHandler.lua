local socket = require("socket")

---@class network_Client_sendHandler
---@field queue string[]
---@field connection TCPSocketClient
---@field offset integer The index to start sending the next message at. Used to continue partial sends.
local T = {
    offset = 0
}
T.__index = T


---@param connection TCPSocketClient
---@return network_Client_sendHandler
function T.new(connection)
    return setmetatable({
        queue = {},
        connection = assert(connection),
    }, T)
end


---Concatinates and formats table of strings together into a new queued message to be sent with flush() 
---TODO: Validation/conversion/sandboxing if any of the strings contain a newline
---@param strings string[]
function T:queueMessage(strings)
    -- Error if strings contains "_END"
    for _,v in ipairs(strings) do
        if v == "_END" then
            error("Cannot send reserved string \"_END\"!", 2)
        end
    end

    table.insert(strings, "_END\n")
    table.insert(self.queue, table.concat(strings, "\n"))
end


---Sends queued messages sequentially until there are no more messages to send, or there is a sending error. 
---Checks if connection is writable first. If not, it returns error "unwritable".
---@return true|nil success `true` when message queue is empty before or after sending
---@return string|"closed"|"timeout"|"partial"|"empty"|"unwritable"|nil err?
function T:flush()
    --#region Make sure the connection is writable
    local _, writable = socket.select({}, {self.connection}, 0) -- Non-blocking
    if #writable == 0 then
        return nil, "unwritable"
    end
    writable = nil
    --#endregion

    if #self.queue == 0 then
        return nil, "empty"
    end

    while #self.queue > 0 do
        local _, err, partial = self.connection:send(self.queue[1], self.offset)

        -- On partial send, continue from the next byte next time this function is called.
        self.offset = (partial and partial+1) or 0

        if err then
            -- Partially sent messages get their own error
            err = (partial and "partial") or err

            return nil, err
        else
            -- Full message sent
            table.remove(self.queue, 1)
        end
    end

    -- All messages sent
    return true
end


return T