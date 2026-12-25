local socket = require("socket")

---@class network_Client_receiveHandler
---@field connection TCPSocketClient
---@field queue string[]
---@field partial string Partially received messages
local T = {
    partial = ""
}
T.__index = T


---@param connection TCPSocketClient
---@return network_Client_receiveHandler
function T.new(connection)
    return setmetatable({
        connection = assert(connection),
        queue = {}
    }, T)
end


---@private
---@param newMessage string
---@return string[]?
function T:combineMessages(newMessage)
    if newMessage == "_END" then
        local completedMessage
        completedMessage, self.queue = self.queue, {}
        return completedMessage
    else
        table.insert(self.queue, newMessage)
    end
end


---Returns whether there are incomming messages
---@private
---@return boolean
function T:isReadable()
    local readable = socket.select({self.connection}, {}, 0) -- Non-blocking
    return #readable == 1
end


---Receives full messages over TCP until an error occurs. Returns a table of a complete message, if it has been fuly recieved.
---@return string[]|nil completedMessage
---@return true|nil anyDataWasReceived
---@return SocketError|"unreadable"|nil err
function T:receive()
    local dataReceived ---@type true?

    while self:isReadable() do
        local message, err, partial = self.connection:receive("*l")

        if partial then
            dataReceived = true
            self.partial = self.partial .. partial
        end

        if message then
            dataReceived = true

            local completed = self:combineMessages(self.partial .. message)
            self.partial = nil -- Reset partial message buffer

            if completed then
                return completed, dataReceived, err
            end
        end

        if err then
            return nil, dataReceived, err
        end
    end

    -- All caught up, or socket is otherwise unreadable
    return nil, dataReceived, "unreadable"
end


return T