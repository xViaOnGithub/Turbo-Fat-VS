-- TODO: Disconnect if too many packets are sent in a set period of time on the server
-- TODO: Add an error in Client:send and close connection if connection:send() returns nil "closed"
-- TODO: Tag entire class and subscripts with LLS
-- TODO: Change LLS alias/class naming scheme to differenciate scripts and classes

local socket = require("socket")
local sendHandler = require("lib.network.src.Client.sendHandler")
local receiveHandler = require("lib.network.src.Client.recieveHandler")
local timeout = require("lib.network.src.Client.timeout")

local unpack = table.unpack or unpack -- Different versions of Lua use different references for this function 

---@class network_Client
---@field sendHandler network_Client_sendHandler
---@field receiveHandler network_Client_receiveHandler
---@field timeout network_Client_timeout
local Client = {
    connection = nil,   ---@type TCPSocketClient

    --#region Callbacks
    -- These are public and can/should be overridden

    ---Once an "_END" message is recieved, sends every message before it as string parameters 
    ---@type function
    ---@param ...? string
    onRecieveMessage = function(...) end,

    ---@param reason network_Client_disconnectReason
    onDisconnect = function(reason) end,

    --#endregion
}
Client.__index = Client


--#region Private functions

---comment
---@param mode string "connect" or "accept"
---@param timeoutSeconds number
---@param refreshSeconds number
---@param ... unknown
---@return table|nil Client
---@return nil|string tcpError
function Client.new(mode, timeoutSeconds, refreshSeconds, ...)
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
    self.receiveHandler = receiveHandler.new(self.connection)
    self.timeout = timeout.new(timeoutSeconds, refreshSeconds)

    return self
end

--#endregion
--#region Private Methods

--#region


---@alias network_Client_disconnectReason
---| "timeout" No data sent or received with timeout duration
---| "closed remotely" Other side closed the connection
---| "closed" This side closed the connection


---@private
---@param reason network_Client_disconnectReason
function Client:close(reason)
    -- TODO: Set a closed flag that is checked before public methods
    self.connection:close()
    self.onDisconnect(reason)
end

--#endregion

---@param dt number
---@return boolean connected "false if the connection was disconnected"
---@return boolean? gracefulDisconnect "If the disconnection was announced by the client (not a timeout). nil if the client is not being disconnected."
function Client:update(dt)
    local connection = self.connection

    if self.timeout:update(dt) then
        self:send("_KEEPALIVE")
    end

    do -- Recieve
        local completedMessage, communicated, err = self.receiveHandler:receive()

        -- Reset timeout if any data was transfered
        if communicated then
            self.timeout:reset()
        end

        if completedMessage then
            self.onRecieveMessage(unpack(completedMessage))
        elseif err == "closed" then
            -- Return and close connection
            self:close("closed remotely")
            return false, true -- Disconnected gracefully    
        -- elseif err == "unreadable" then
        -- elseif err == "timeout" then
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
            self:close("closed remotely")
            return false, false -- Other side closed connection
        end

        -- Reset timeout timer if any data was sent
        if success or err == "partial" then
            self.timeout:reset()
        end
    end

    -- Timeout
    if self.timeout:timedOut() then
        self:close("timeout")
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


function Client:disconnect()
    self:close("closed")
end


--#endregion


return Client