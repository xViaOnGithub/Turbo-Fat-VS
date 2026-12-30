local network = require("lib.network")

--#region Get configuration from script args
local ADDRESS, PORT, MAX_CLIENTS, CLIENT_TIMEOUT_SECONDS, CLIENT_REFRESH_SECONDS = ...
ADDRESS = ADDRESS or "*"
PORT = tonumber(PORT) or 0
MAX_CLIENTS = tonumber(MAX_CLIENTS) or 2
CLIENT_TIMEOUT_SECONDS = tonumber(CLIENT_TIMEOUT_SECONDS) or 10
CLIENT_REFRESH_SECONDS = tonumber(CLIENT_REFRESH_SECONDS) or 5
--#endregion

local server = network.newServer(ADDRESS, PORT, MAX_CLIENTS, CLIENT_TIMEOUT_SECONDS, CLIENT_REFRESH_SECONDS)

local unpack = table.unpack or unpack

--#region Delta time function
local lastClock

--- Returns how much time has passed since this function has last been ran
--- @return number
local function getDt()
    local clock = os.clock()
    local dt = (lastClock and (clock - lastClock)) or 0
    lastClock = clock
    return dt
end
--#endregion


---Weak values
---@type {integer: network_Client}
local playerIDs = {}
setmetatable({},{__mode = 'v'})

local clientIdCounter = 1
local clientMeta = setmetatable({}, {__mode = 'k'}) -- Weak keys


local clientCallbacks = {
    ["REQUEST PLAYER IDS"] = function(sender, playerCount)
        local newPlayerIDs = {}

        -- Get unused player IDs
        for _ = 1, tonumber(playerCount) do
            local i = 0
            repeat i = i + 1 until not playerIDs[i]
            table.insert(newPlayerIDs, i)
            print("Assigned player " .. i .. ".")
            -- Track player IDs
            playerIDs[i] = sender
        end

        -- Tell the sender their new IDs (so they can make LocalPlayers)
        sender:send("YOUR NEW PLAYER IDS", unpack(newPlayerIDs))

        -- Tell other Clients the new player IDs (so they can make RemotePlayers)
        for c in server:eachClient() do
            if c ~= sender then
                c:send("NEW PLAYERS JOINED", unpack(newPlayerIDs))
            end
        end
    end,

    ["REMOTE PLAYER GAME EVENT"] = function(_, targetPlayer, ...)
        local targetClient = playerIDs[tonumber(targetPlayer)]
        targetClient:send("GAME EVENT", targetPlayer, ...)
    end
}



function server.onClientConnect(client)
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
    clientMeta[client] = newClientData

    --#endregion
    --#region Tell the new client it's ID
    -- client:send("YOUR ID", id)
    --#endregion

    -- Send "NEW PLAYERS JOINED" to tell the joining Client about existing Players
    do
        local otherPlayers = {}
        for playerID,c in pairs(playerIDs) do
            if c ~= client then
                table.insert(otherPlayers,playerID)
            end
        end
        client:send("NEW PLAYERS JOINED", unpack(otherPlayers))
    end

    function client.onRecieveMessage(message, ...) -- TODO: What if message is empty?
        print("Recieved message \"" .. message .. "\"  from client " .. id .. " with " .. tostring(#{...}) .. " parameters.")

        if clientCallbacks[message] then
            clientCallbacks[message](client, ...)
        end
    end

    function client.onDisconnect(reason)
        print("Client " .. id .. " disconnected. Reason: " .. reason)

        local disconnectingPlayers = {}
        for playerID,playerClient in pairs(playerIDs) do
            if playerClient == client then
                table.insert(disconnectingPlayers, playerID)
            end
        end

        -- Tell other Clients which players left so they can remove them
        for c in server:eachClient() do
            if c ~= client then
                c:send("PLAYERS LEFT", unpack(disconnectingPlayers))
            end
        end

        for _,playerID in ipairs(disconnectingPlayers) do
            print("Removed player ".. playerID .. " from disconnecting Client " .. id .. ".")
            playerIDs[playerID] = nil
        end
    end
end


local startTimer = 5
while true do
    local dt = getDt()
    server:update(dt)

    --[[
    -- Start game automatically after 5 seconds
    -- TODO: Reset game timer if there's less than 2 Clients
    local lastStartTimer = startTimer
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
        for c in server:eachClient() do
            c:send("START MATCH")
        end
        startTimer = 5
    end

    -- TODO: Time out clients that take too long to initialize
end
