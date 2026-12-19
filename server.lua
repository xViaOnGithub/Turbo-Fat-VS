local network = require("lib.network")

--#region Get configuration from script args
local ADDRESS, PORT, MAX_CLIENTS, CLIENT_TIMEOUT_SECONDS = ...
ADDRESS = ADDRESS or "*"
PORT = tonumber(PORT) or 0
MAX_CLIENTS = tonumber(MAX_CLIENTS) or 1
CLIENT_TIMEOUT_SECONDS = tonumber(CLIENT_TIMEOUT_SECONDS) or 10
--#endregion

local server = network.newServer(ADDRESS, PORT, MAX_CLIENTS)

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



function server.onClientConnect(client)
    local clientString = tostring(client) -- Used in logs
    print("New client: " .. clientString)

    function client.onRecieveMessage(message, ...)
        local params = {...}
        print("Recieved message \"" .. message .. "\"  from client (" ..clientString .. ") with " .. tostring(#params) .. " parameters.")
        
        -- TODO: Make this a table of functions that gets looked up
        if message == "garbage" then
            for otherClient in pairs(server.clients) do -- TODO: Don't use server.clients directly, make an iterator
                if otherClient ~= client then
                    -- Send garbage back in the same column
                    otherClient:send("garbage", params[1])
                end
            end
        else
            print("Message \"" .. message .. "\" from client (" .. clientString .. ") doesn't have a function attached!")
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


-- TODO: Warning (or callback?) when client hasnt responded in a configurable amount of time
while true do
    local dt = getDt()
    server:update(dt)
end
