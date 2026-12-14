-- TODO: Disconnect if too many packets are sent in a set period of time

local socket = require("socket")


local Client = {
    connection = nil,   ---@type TCPSocketClient
    seen = 0,           ---@type number How long it has been since the last communication with the client
    sendQueue = nil,     ---@type table Messages to send to server. For internal use only.

    ---Messages receieved from the client.
    ---Once the message "_END" is recieved, every message in the table before "_END" is passed into onRecieveMessage() and the table is cleared.
    ---@type table
    recieveQueue = nil,

    --#region Callbacks
    -- These are public and can/should be overridden
    -- TODO: Should these be in their own table?
    -- TODO: Format with Lua Language Server to indicate that these values can be overriden

    ---Once an "_END" message is recieved, sends every message before it as string parameters 
    ---@type function
    ---@param ...? string
    onRecieveMessage = function(...) end,

    --#endregion
}
Client.__index = Client


--#region Private functions

function Client.new(connection)
    return setmetatable({
        connection = connection,
        recieveQueue = {},
        sendQueue = {},
    }, Client)
end

--#endregion
--#region Private Methods

---@param dt number
---@param timeoutSeconds number
---@return boolean "Whether to disconnect the client"
---@return boolean? "If the disconnection was announced by the client. nil if the client is not being disconnected."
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
            -- Return that Client has announced it's disconnection
            return true, true
        end

        -- Reset timeout timer
        self.seen = 0

        if err then
            print("Recieve error: ".. err)
            -- TODO: Pass this error somewhere
        else
            --#region TODO: Make this it's own private method
            local recieveQueue = self.recieveQueue

            if line == "_END" then
                self.onRecieveMessage(table.unpack(recieveQueue))

                -- Clear self.recieveQueue
                for i = 1, #recieveQueue do
                    recieveQueue[i] = nil
                end
            else
                table.insert(recieveQueue, tostring(line))
            end
            --#endregion
        end
    end

    if writable then
        local sendQueue = self.sendQueue
        for i = 1, #sendQueue do
            connection:send(sendQueue[1]) -- TODO: What to do if this errors?
            table.remove(sendQueue, 1)
        end
    end

    -- If timed out, return that if disconnected unnanounced
    if self.seen >= timeoutSeconds then
        return true, false
    end

    -- Return that the client remains connected
    return false
end

--#endregion
--#region Public Methods

---Sends each parameter together in a message.
---Note: Each parameter will be converted to a string before sending.
---@param ... string At least one input required
function Client:send(...)
    local sendQueue = self.sendQueue
    local params = {...}

    -- Error if a empty message is sent
    if #params == 0 then
        error("No parameters sent!", 2)
    end

    for _,v in ipairs(params) do
        local param = tostring(v)

        -- Error if param is "_END"
        -- TODO: This needs a better solution that doesn't stop the server. If a client tricks the server into sending "_END", the whole server will stop!
        if param == "_END" then
            error("Cannot send reserved string \"_END\"!", 2)
        end
        table.insert(sendQueue, param .. "\n")
    end

    table.insert(sendQueue, "_END\n")
end

--#endregion


return Client