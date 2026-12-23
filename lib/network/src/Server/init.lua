local socket = require("socket")
local Client = require("lib.network.src.Client")

---@class network_Server
---@field private connection TCPSocketServer
---@field private clients table<network_Client, boolean> Clients are stored as keys so they can be easily derefrenced by setting their values to nil
local Server = {
    ---Seconds between messages until a client sends a message to keep the connection alive and prevent a timeout. Should be less than timeoutSeconds
    ---@private
    ---@type number
    refreshSeconds = 5,

    ---@private
    ---@type number
    maxClients = 4,

    ---Seconds between messages before a client is automaically disconnected
    ---@private
    ---@type number
    timeoutSeconds = 10,

    --#region Callbacks
    -- These are public and can/should be overridden

    ---Ran when a Client is connected, with the new Client
    ---@type function
    onClientConnect = function() end,

    --#endregion
}
Server.__index = Server

--#region Public Functions

---@param address string
---@param port integer
---@param maxClients? integer Max amount of clients that can be connected at once
---@param timeoutSeconds? number
---@param refreshSeconds? number
---@return network_Server
function Server.new(address, port, maxClients, timeoutSeconds, refreshSeconds)
    -- Create a non-blocking TCP master object with luasocket
    local tcp = assert(socket.bind(address, port))
    tcp:settimeout(0)

    ---@type network_Server
    local self = {
        clients = {},
        connection = tcp,
        timeoutSeconds = timeoutSeconds,
        refreshSeconds = refreshSeconds,
        maxClients = maxClients,
    }
    setmetatable(self, Server)
    return self
end

--#endregion
--#region Public Methods

---Accepts new clients, sends/recieves messages, and manages connected Clients.
---This should be ran in a loop.
---@param dt number Time since the last call in seconds.
---@return string|nil acceptErr "Error passed"
function Server:update(dt)
    local acceptErr

    -- Accept incoming clients
    while true do
        -- TODO: If server is full, accept clients but then send them a message that the server is full and then close the connection
        --#region Skip accepting clients if server is full
        if self:clientCount() >= self.maxClients then
            -- Server is full, skip accepting new clients
            -- TODO: Non-blocking Clients (so all of them) just get stuck in limbo on the other side during this! Excess Clients should be accepted and immeadiately rejected. 
            break
        end
        --#endregion

        local newClient, err = Client.new("accept", 10, 5, self.connection)

        if newClient then
            self.clients[newClient] = true
            self.onClientConnect(newClient)
        else
            -- Return TCP accept error, unless it's "timeout", which means it just ran out of clients to accept.
            acceptErr = (err ~= "timeout") and err
            break
        end
    end

    -- print(self:clientCount(), self.maxClients)

    -- Update all Clients
    do
        -- Create an separate array of client that is safe to iterate
        local toProcess = {}
        for client,_ in self:eachClient() do
            table.insert(toProcess, client)
        end

        -- Update each Client, derefrence on disconnect
        for _,client in pairs(toProcess) do
            local connected, disconnectWasAnnounced = client:update(dt)

            -- Dereference disconnecting Clients from self.clients
            if not connected then
                self.clients[client] = nil
            end
        end
    end

    return acceptErr
end


---Iterator
---@return fun(): network_Client?
function Server:eachClient()
    local k
    local clients = self.clients
    return function ()
        k = next(clients, k)
        return k
    end
end


---Simple shortcut to count the total amount of connected Clients
---@return integer
function Server:clientCount()
    local c = 0
    for _ in self:eachClient() do
        c = c + 1
    end
    return c
end

--#endregion


return Server