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


local clientIdCounter = 1
local clientMeta = setmetatable({}, {__mode = 'k'}) -- Weak keys


---@param client network_Client
local function sendPeerPlayerCounts(client)
    local message = {"PEER PLAYER COUNTS"}

    for c,v in pairs(clientMeta) do
        if c ~= client then
            if v.initialized then
                table.insert(message, v.id)
                table.insert(message, v.players)
            else
                print("Client of ID " .. v.id .. " is not initialized yet, skipping telling other clients it's player count!")
            end
        end
    end

    client:send(unpack(message))
end


local clientCallbacks = {
    INITIALIZE = function(sender, playerCount)
        clientMeta[sender].players = tonumber(playerCount)
        sendPeerPlayerCounts(sender)
    end,
}



function server.onClientConnect(client)
    local clientString = tostring(client) -- Used in logs
    print("New client: " .. clientString)

    --#region Set up the new client data locally

    local id = clientIdCounter
    clientIdCounter = clientIdCounter + 1

    -- TODO: Should this be a metatable?
    local newClientData = {
        initialized = false,
        players = nil,
        id = id -- Simple numberic ID
    }
    clientMeta[client] = newClientData

    --#endregion
    --#region Tell the new client it's ID
    client:send("YOUR ID", id)
    --#endregion

    function client.onRecieveMessage(message, ...) -- TODO: What if message is empty?
        print("Recieved message \"" .. message .. "\"  from client " .. id .. " with " .. tostring(#{...}) .. " parameters.")

        if clientCallbacks[message] then
            clientCallbacks[message](client, ...)
        end
    end

    function client.onDisconnect(reason)
        print("Client " .. id .. " disconnected. Reason: " .. reason)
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
