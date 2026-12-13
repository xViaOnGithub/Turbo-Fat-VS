local socket = require("socket")


------------------
-- Client CLASS --
------------------
--#region Client class definition

local Client = {
    close = false,      ---@type boolean true to disconnect the client
    connection = nil,   ---@type TCPSocketClient
    seen = 0,           ---@type number How long it has been since the last communication with the client
}
Client.__index = Client

---------------
-- FUNCTIONS --
---------------
--#region PRIVATE

function Client.new(connection)
    return setmetatable({
        connection = connection,
    }, Client)
end

--#endregion
--#region PUBLIC
--#endregion
-------------
-- METHODS --
-------------
--#region PRIVATE

---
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
                print("Recieved: " .. line)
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


--#endregion
------------------
-- Server CLASS --
------------------
--#region
local Server = {
    connection = nil, ---@type TCPSocketServer
    clients = {}, ---@type table Clients are stored as keys so they can be easily derefrenced by setting their values to nil
    timeoutSeconds = 10 ---@type number How long Clients stay connected between messages before they are disconnected by the Server
}
Server.__index = Server

--#region Private Functions

---@param address string
---@param port integer
---@param maxClients? integer Max amount of clients that can be connected at once
---@param timeoutSeconds? integer How long a client can wait between sending messages before it is disconnected
---@return TCPSocketServer
function Server.new(address, port, maxClients, timeoutSeconds)
    -- Create a non-blocking TCP master object with luasocket
    local tcp = assert(socket.bind(address, port, maxClients))
    tcp:settimeout(0)

    -- TODO: Make sure the port is correct

    local self = {
        timeoutSeconds = timeoutSeconds,
        connection = tcp
    }
    setmetatable(self, Server)
    return self
end

--#endregion
--#region Public Methods

---Accepts new clients, sends/recieves messages, and manages connected Clients.
---This should be ran in a loop.
---@param dt number Time since the last call in seconds.
function Server:update(dt)
    --#region Attempt to accept clients until it fails
    while true do
        local newClientConnection, err = self.connection:accept()
        if newClientConnection then
            local newClient = Client.new(newClientConnection)
            self.clients[newClient] = true
        else
            if err ~= "timeout" then
                print("accept error: " .. err)
            end
            break
        end
    end
    --#endregion

    --#region Update all clients
    local timeoutSeconds = self.timeoutSeconds
    for client,_ in pairs(self.clients) do
        client:update(dt, timeoutSeconds)
    end
    --#endregion

    --#region Clean up closed clients
    -- TODO: Add some sort of callback
    for client in pairs(self.clients) do
        if client.close then
            client.connection:close()
            self.clients[client] = nil -- Destroy this Client
            print("Closing connection with client")
        end
    end
    --#endregion
end

--#endregion


--#endregion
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