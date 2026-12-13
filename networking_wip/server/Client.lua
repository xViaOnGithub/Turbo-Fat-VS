local socket = require("socket")


local Client = {
    close = false,      ---@type boolean true to disconnect the client
    connection = nil,   ---@type TCPSocketClient
    seen = 0,           ---@type number How long it has been since the last communication with the client

    -- Callbacks
    -- These are public and can/should be overridden
    -- TODO: Should these be in their own table?
    -- TODO: Format with Lua Language Server to indicate that these values can be overriden 
    onRecieveMessage = function() end, ---@type function Ran when a message is receieved, with the message
}
Client.__index = Client


--#region Private functions

function Client.new(connection)
    return setmetatable({
        connection = connection,
    }, Client)
end

--#endregion
--#region Private Methods

function Client:update(dt, timeoutSeconds)
    local connection = self.connection

    -- Increase the timeout timer
    self.seen = self.seen + dt

    -- Get whether this client can be read from or written to
    local readable, writable, selectErr = socket.select({connection}, {connection}, 0) -- Non-blocking
    readable = #readable > 0
    writable = #writable > 0

    if readable then
        local line, err = connection:receive() -- Wait for the client to send something, recieve until end of line (\n)
        if err == "closed" then
            -- Client has disconnected (but has announced it)
            print("Client disconnected gracefully")
            self.close = true
            return
        else
            -- Got response from client

            -- Reset timeout timer
            -- Should recieving errors still reset this?
            self.seen = 0

            if err then
                print("Recieve error: ".. err)
            else
                self.onRecieveMessage(line)
            end
        end
    end

    --[[
    if writable then
    end
    ]]

    -- Mark as closed if timed-out
    if self.seen >= timeoutSeconds then
        self.close = true
        print("Client timed out")
        return
    end
end

--#endregion


return Client