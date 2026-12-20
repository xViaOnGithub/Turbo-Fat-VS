local network = require("lib.network")

--#region Get configuration from script args
local ADDRESS, PORT, MAX_CLIENTS, CLIENT_TIMEOUT_SECONDS, CLIENT_REFRESH_SECONDS = ...
ADDRESS = ADDRESS or "*"
PORT = tonumber(PORT) or 0
MAX_CLIENTS = tonumber(MAX_CLIENTS) or 1
CLIENT_TIMEOUT_SECONDS = tonumber(CLIENT_TIMEOUT_SECONDS) or 10
CLIENT_REFRESH_SECONDS = tonumber(CLIENT_REFRESH_SECONDS) or 5
--#endregion

local server = network.newServer(ADDRESS, PORT, MAX_CLIENTS, CLIENT_TIMEOUT_SECONDS, CLIENT_REFRESH_SECONDS)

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


local clientCallbacks = {
    garbage = function(client, column)
        for otherClient in server:eachClient() do
            if otherClient ~= client then
                -- Send garbage back in the same column
                otherClient:send("garbage", column)
            end
        end
    end,
    attack = function(client, attackStrength)
        -- Send the attack back to all other clients
        for otherClient in server:eachClient() do
            if otherClient ~= client then
                otherClient:send("attack", attackStrength)
            end
        end
    end
}

function server.onClientConnect(client)
    local clientString = tostring(client) -- Used in logs
    print("New client: " .. clientString)

    function client.onRecieveMessage(message, ...) -- TODO: What if message is empty?
        print("Recieved message \"" .. message .. "\"  from client (" ..clientString .. ") with " .. tostring(#{...}) .. " parameters.")

        if clientCallbacks[message] then
            clientCallbacks[message](client, ...)
        end
    end

    function client.onDisconnect()
        print("Client (" .. clientString .. ") disconnected.")

        --[[
        if announced then
            print("Client (" .. clientString .. ") disconnected gracefully.")
        else
            print("Client (" .. clientString .. ") timed out.")
        end
        ]]
    end
end

while true do
    local dt = getDt()
    server:update(dt)
end
