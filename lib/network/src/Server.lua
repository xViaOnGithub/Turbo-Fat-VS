-- TODO: Only one message can be send and one recieved per client per call of server:update(). Should this be configurable?


local socket = require("socket")
local Client = require("lib.network.src.Client")

local Server = {
    connection = nil, ---@type TCPSocketServer
    clients = {}, ---@type table Clients are stored as keys so they can be easily derefrenced by setting their values to nil
    refreshSeconds = 5, ---@type number Seconds between messages until a client sends a message to keep the connection alive and prevent a timeout. Should be less than timeoutSeconds
    timeoutSeconds = 10, ---@type number Seconds between messages before a client is automaically disconnected

    -- Callbacks
    -- These are public and can/should be overridden
    -- TODO: Should these be in their own table?
    -- TODO: Format with Lua Language Server to indicate that these values can be overriden 
    onClientConnect = function() end, ---@type function Ran when a Client is connected, with the new Client
}
Server.__index = Server

--#region Private Functions

---@param address string
---@param port integer
---@param maxClients? integer Max amount of clients that can be connected at once
---@param timeoutSeconds? number
---@param refreshSeconds? number
---@return TCPSocketServer
function Server.new(address, port, maxClients, timeoutSeconds, refreshSeconds)
    -- Create a non-blocking TCP master object with luasocket
    local tcp = assert(socket.bind(address, port, maxClients))
    tcp:settimeout(0)

    local self = {
        connection = tcp,
        timeoutSeconds = timeoutSeconds,
        refreshSeconds = refreshSeconds,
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

    -- Update all Clients
    do
        -- Create an separate array of client that is safe to iterate
        local toProcess = {}
        for client,_ in pairs(self.clients) do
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
function Server:eachClient()
    local k
    local clients = self.clients
    return function ()
        k = next(clients, k)
        return k
    end
end

--#endregion


return Server