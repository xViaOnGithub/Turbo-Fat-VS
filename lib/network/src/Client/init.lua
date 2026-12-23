-- TODO: Disconnect if too many packets are sent in a set period of time on the server
-- TODO: Add an error in Client:send and close connection if connection:send() returns nil "closed"

local socket = require("socket")
local sendHandler = require("lib.network.src.Client.sendHandler")

local unpack = table.unpack or unpack -- Different versions of Lua use different references for this function 

---@class network_Client
---@field sendHandler network_Client_sendHandler
local Client = {
    connection = nil,   ---@type TCPSocketClient

    --#region
    ---Called with new messages as they are recieved.
    ---Messages are converted to strings.
    ---Once the message "_END" is recieved, a table of every message it is returned.
    ---@type function
    receiveHandler = nil,

    ---@type function
    timeoutHandler = nil,

    --#endregion

    --#region Callbacks
    -- These are public and can/should be overridden

    ---Once an "_END" message is recieved, sends every message before it as string parameters 
    ---@type function
    ---@param ...? string
    onRecieveMessage = function(...) end,

    onDisconnect = function(announced) end,

    --#endregion
}
Client.__index = Client


--#region Coroutine functions (TODO: Convert to objects in their own scripts)

local function handleReceived()
    local receieved = {}
    local complete = false
    while true do
        -- Wait for the next call.
        -- Return the table of all previous messages if the last message was "_END"
        local newMessage = tostring(coroutine.yield((complete and receieved) or nil))

        -- If the message was completed during the last call, start a new table
        if complete then
            receieved = {}
        end

        -- Check if this message completes it
        complete = newMessage == "_END"

        -- If the message is not complete yet, 
        if not complete then
            table.insert(receieved, newMessage)
        end
    end
end

---Should be wrapped in a coroutine.
---@param timeout number How many seconds between communications can pass before the connection is automaically closed.
---@param refresh number How many seconds between communications until mode `"update"` returns true once to signal that a keepalive message should be sent. 
local function timeoutHandler(timeout, refresh)
    local refreshSent = false
    local seen = 0  ---@type number How long it has been since the last communication with the client
    local rtrn
    while true do
        local mode, dt = coroutine.yield(rtrn)
        rtrn = nil

        if mode == "update" then
            seen = seen + dt

            if (not refreshSent) and (seen > refresh) then
                -- Return that a keepalive message should be sent
                rtrn = true
            end

        elseif mode == "check" then
            -- Return whether connection timed out
            rtrn = seen >= timeout

        elseif mode == "reset" then
            seen = 0
            refreshSent = false

        else
            error("Unknown mode \"" .. tostring(mode) .. "\"", 2)
        end
    end
end

--#endregion



--#region Private functions

---comment
---@param mode string "connect" or "accept"
---@param timeout number
---@param refresh number
---@param ... unknown
---@return table|nil Client
---@return nil|string tcpError
function Client.new(mode, timeout, refresh, ...)
    local self = setmetatable({
    }, Client)

    --#region create tcp connection
    do
        local connection, err

        if mode == "accept" then
            local params = {...}
            connection, err = params[1]:accept()
        elseif mode == "connect" then
            connection, err = socket.connect(...)
        else
            error("Unknown mode \"" .. tostring(mode) .. "\".", 2)
        end

        if not connection then
            return nil, err
        end

        connection:settimeout(0) -- Non-blocking
        self.connection = connection
    end
    --#endregion

    self.sendHandler = sendHandler.new(self.connection)

    --#region
    self.receiveHandler = coroutine.wrap(handleReceived)
    self:receiveHandler() -- Initialize

    self.timeoutHandler = coroutine.wrap(timeoutHandler)
    self.timeoutHandler(timeout, refresh)
    --#endregion

    return self
end

--#endregion
--#region Private Methods

-- TODO: Disconnect reason/gracefulness/some other way to tell if it was a timeout or error or was closed properly
-- TODO: Maybe this could also have a public version?
function Client:disconnect()
    self.connection:close()
    self.onDisconnect()
end

---@param dt number
---@return boolean connected "false if the connection was disconnected"
---@return boolean? gracefulDisconnect "If the disconnection was announced by the client (not a timeout). nil if the client is not being disconnected."
function Client:update(dt)
    local connection = self.connection
    local timeout = self.timeoutHandler

    local sendKeepAlive = timeout("update", dt)
    if sendKeepAlive then self:send("_KEEPALIVE") end

    -- Get whether this client can be read from or written to
    local readable, _, selectErr = socket.select({connection}, {}, 0) -- Non-blocking
    readable = #readable > 0

    if readable then
        local message, err = connection:receive("*l") -- Wait for the client to send something, recieve until end of line (\n)

        -- Return and close connection if other sides announced it's disconnection
        if err == "closed" then
            self:disconnect()
            return false, true -- Disconnected gracefully
        end

        -- Reset timeout timer
        timeout("reset")

        if err then
            print("Recieve error: ".. err)
            -- TODO: Pass this error somewhere
        else
            local completedMessage = self.receiveHandler(message)

            if completedMessage then
                self.onRecieveMessage(unpack(completedMessage))
            end
        end
    end

    do -- Write
        -- TODO: Check if connection is writable in flush() so flush() can be used in other places
        local success, err = self.sendHandler:flush()

        if err == "unwritable" then
            -- TODO: What should be done if this happens?
            error("Connection is unwritable")
        end

        -- Disconnect if closed
        if err == "closed" then
            self:disconnect()
            return false, false -- Other side closed connection
        end

        -- Reset timeout timer if any data was sent
        if success or err == "partial" then
            timeout("reset")
        end
    end

    -- Timeout
    if timeout("check") then
        self:disconnect()
        return false, false -- Disconnected unannounced
    end

    return true -- Still connected
end

--#endregion
--#region Public Methods

---Queues a message of (one or) multiple strings to be sent when Client:update is ran()
---@param ... string|any Each parameter will be converted to a string before sending.
---@return boolean success False when no parameters are sent
function Client:send(...)
    local params = {...}

    if #params == 0 then return false end

    -- Convert each parameter to a string
    for i,v in ipairs(params) do
        params[i] = tostring(v)
    end

    self.sendHandler:queueMessage(params)
    return true
end

--#endregion


return Client