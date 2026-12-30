local network = require("lib.network")
local unpack = table.unpack or unpack

---@class GameServer
---@field private address string
---@field private port integer
---@field private maxClients integer
---@field private clientTimeoutSeconds number
---@field private clientRefreshSeconds number
---@field private server network_Server
---@field private clientMeta table<[network_Client, table]> -- Weak keys
---@field private players table<[integer, network_Client]> -- Weak values
---@field private clientCallbacks table<[string, fun(self: GameServer, sender: network_Client, ...: string)]>
local GameServer = {
    address = "*",
    port = 0,
    maxClients = 2,
    clientTimeoutSeconds = 10,
    clientRefreshSeconds = 5,
    clientCallbacks = {}
}
GameServer.__index = GameServer


-- TODO: Get rid of this
local clientIdCounter = 1


---@param address? string
---@param port? integer
---@param maxClients? integer
---@param clientTimeoutSeconds? number
---@param clientRefreshSeconds? number
---@return table
function GameServer.new(address, port, maxClients, clientTimeoutSeconds, clientRefreshSeconds)
    local self = setmetatable({
        address = address,
        port = port,
        maxClients = maxClients,
        clientTimeoutSeconds = clientTimeoutSeconds,
        clientRefreshSeconds = clientRefreshSeconds,

        clientMeta = setmetatable({}, {__mode = 'k'}), -- Weak keys
        players = setmetatable({}, {__mode = 'v'}), -- Weak values
    }, GameServer)

    self.server = network.newServer(self.address, self.port, self.maxClients, self.clientTimeoutSeconds, self.clientRefreshSeconds)


    function self.server.onClientConnect(client)
        local clientString = tostring(client) -- Used in logs
        print("New client: " .. clientString)

        --#region Set up the new client data locally

        -- TODO: Is Client ID needed anymore?
        local id = clientIdCounter
        clientIdCounter = clientIdCounter + 1

        -- TODO: Should this be a metatable?
        local newClientData = {
            initialized = false,
            id = id -- Simple numberic ID
        }
        self.clientMeta[client] = newClientData

        --#endregion
        --#region Tell the new client it's ID
        -- client:send("YOUR ID", id)
        --#endregion

        -- Send "NEW PLAYERS JOINED" to tell the joining Client about existing Players
        do
            local otherPlayers = {}
            for playerID,c in pairs(self.players) do
                if c ~= client then
                    table.insert(otherPlayers,playerID)
                end
            end
            client:send("NEW PLAYERS JOINED", unpack(otherPlayers))
        end

        function client.onRecieveMessage(message, ...) -- TODO: What if message is empty?
            print("Recieved message \"" .. message .. "\"  from client " .. id .. " with " .. tostring(#{...}) .. " parameters.")

            if self.clientCallbacks[message] then
                self.clientCallbacks[message](self, client, ...)
            else
                -- TODO
            end
        end

        function client.onDisconnect(reason)
            print("Client " .. id .. " disconnected. Reason: " .. reason)

            local disconnectingPlayers = {}
            for playerID,playerClient in pairs(self.players) do
                if playerClient == client then
                    table.insert(disconnectingPlayers, playerID)
                end
            end

            -- Tell other Clients which players left so they can remove them
            for c in self.server:eachClient() do
                if c ~= client then
                    c:send("PLAYERS LEFT", unpack(disconnectingPlayers))
                end
            end

            for _,playerID in ipairs(disconnectingPlayers) do
                print("Removed player ".. playerID .. " from disconnecting Client " .. id .. ".")
                self.players[playerID] = nil
            end
        end
    end


    return self
end


--#region

GameServer.clientCallbacks["REQUEST PLAYER IDS"] = function(self, sender, playerCount)
    local newPlayerIDs = {}

    -- Get unused player IDs
    for _ = 1, tonumber(playerCount) do
        local i = 0
        repeat i = i + 1 until not self.players[i]
        table.insert(newPlayerIDs, i)
        print("Assigned player " .. i .. ".")
        -- Track player IDs
        self.players[i] = sender
    end

    -- Tell the sender their new IDs (so they can make LocalPlayers)
    sender:send("YOUR NEW PLAYER IDS", unpack(newPlayerIDs))

    -- Tell other Clients the new player IDs (so they can make RemotePlayers)
    for c in self.server:eachClient() do
        if c ~= sender then
            c:send("NEW PLAYERS JOINED", unpack(newPlayerIDs))
        end
    end
end


GameServer.clientCallbacks["REMOTE PLAYER GAME EVENT"] = function(self, _, targetPlayer, ...)
    local targetClient = self.players[tonumber(targetPlayer)]
    targetClient:send("GAME EVENT", targetPlayer, ...)
end

--#endregion

-- TODO Remove
local startTimer = 5

function GameServer:update(dt)
    self.server:update(dt)

    --[[
    -- Start game automatically after 5 seconds
    startTimer = startTimer - dt
    if startTimer <= 0 and lastStartTimer > 0 then
        print("5 seconds have passed, starting match!")
        for c in server:eachClient() do
            c:send("START MATCH")
        end
    end
    --]]

    -- Start game automatically every 5 seconds
    startTimer = startTimer - dt
    if startTimer <= 0 then
        for c in self.server:eachClient() do
            c:send("START MATCH")
        end
        startTimer = 5
    end

    -- TODO: Time out clients that take too long to initialize
end


return GameServer