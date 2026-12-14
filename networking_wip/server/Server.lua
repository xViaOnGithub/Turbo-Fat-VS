-- TODO: Only one message can be send and one recieved per client per call of server:update(). Should this be configurable?


local socket = require("socket")
local Client = require("Client")

local Server = {
    connection = nil, ---@type TCPSocketServer
    clients = {}, ---@type table Clients are stored as keys so they can be easily derefrenced by setting their values to nil
    timeoutSeconds = 10, ---@type number How long Clients stay connected between messages before they are disconnected by the Server

    -- Callbacks
    -- These are public and can/should be overridden
    -- TODO: Should these be in their own table?
    -- TODO: Format with Lua Language Server to indicate that these values can be overriden 
    onClientConnect = function() end, ---@type function Ran when a Client is connected, with the new Client
    onClientDisconnect = function() end, ---@type function Ran when a Client is disconnected, with the Client (TODO: and a boolean of if it was announced or was a timeout)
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
            self.onClientConnect(newClient)
        else
            if err ~= "timeout" then
                print("accept error: " .. err)
            end
            break
        end
    end
    --#endregion

    --TODO: The next two steps can be combined if a safe iterator that can handle keys being deleted is used

    --#region Update all clients
    local timeoutSeconds = self.timeoutSeconds
    local clientsToDisconnect = {} -- Keys are Clients that are disconnecting, value is a boolean of whether the disconnection was announced (TODO: use ---@ to properly document this)

    for client,_ in pairs(self.clients) do
        local disconnect, disconnectWasAnnounced = client:update(dt, timeoutSeconds)

        if disconnect then
            clientsToDisconnect[client] = disconnectWasAnnounced
        end
    end
    --#endregion

    --#region Clean up closed clients
    for client,announced in pairs(clientsToDisconnect) do
        client.connection:close()
        self.onClientDisconnect(client, announced)
        self.clients[client] = nil -- Dereference this Client
    end

    -- Remove Client references from clientsToDisconnect
    clientsToDisconnect = nil
    --#endregion

end

--#endregion


return Server