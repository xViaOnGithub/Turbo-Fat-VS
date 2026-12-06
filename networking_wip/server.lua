local socket = require("socket")


local CLIENT_TIMEOUT_SECONDS = 10



-- Set up a TCP port
local server = socket.tcp() -- Create a TCP master object
-- FIXME: Sometimes binds to the wrong port. Might be a result of the port being used by something else?
server:bind("127.0.0.1", 40000) -- Bind to port 40000
server:settimeout(0) -- Non-blocking
server:listen(3) -- 3 max clients
-- if not server then error() end


--
-- Print the server's socket name
local serverName, serverPort = server:getsockname()
print(serverName .. ":" .. serverPort)




--#region Client class definition

---Clients are automatically stored here as keys
---To destroy a client, 
local clients = {}

local Client = {
    close = false, -- Set true to disconnect the client
    connection = nil, -- socket TCP client object
    seen = 0, -- How long it has been since the last communication with the client
}
Client.__index = Client


function Client.new(connection)
    local self = setmetatable({
        connection = connection,
    }, Client)

    clients[self] = true -- Create entry in clients list

    return self
end

-- Iterator
function Client.eachClient()
    local k
    return function()
        k = next(clients, k)
        return k
    end
end


-- Clean up closed clients
-- TODO: Add some sort of callback
function Client.closePending()
    for client in Client.eachClient() do
        if client.close then
            client.connection:close()
            clients[client] = nil -- Destroy this Client
            print("Closing connection with client")
        end
    end
end

--#endregion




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

-- TODO: Warning (or callback?) when client hasnt responded in a configurable amount of time
while true do
    local dt = getDt()

    -- Accept all incoming clients
    while true do
        local newClientConnection, err = server:accept()
        if newClientConnection then
            Client.new(newClientConnection)
        else
            if err ~= "timeout" then
                print("accept error: " .. err)
            end
            break
        end
    end

    --[[
    -- Print how many clients are connected
    local count = 0
    for _ in Client.eachClient() do
        count = count + 1
    end
    print(count .. " clients connected")
    --]]

    for client in Client.eachClient() do
        local connection = client.connection

        -- Increase the timeout timer
        client.seen = client.seen + dt

        -- Get whether this client can be read from or written to
        local readable, writable, selectErr = socket.select({connection}, {connection}, 0) -- Non-blocking
        readable = #readable > 0
        writable = #writable > 0

        if readable then
            local line, err = connection:receive() -- Wait for the client to send something, recieve until end of line (\n)
            if err == "closed" then
                -- Client has disconnected (but has announced it)
                print("Client disconnected gracefully")
                client.close = true
            else
                -- Got response from client

                -- Reset timeout timer
                -- Should recieving errors still reset this?
                client.seen = 0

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
    end



    -- Mark clients that have not communicated within the timeout for disconnection (to catch unannounced disconnects)  
    -- TODO: Regular pings to prevent idle clients from being disconnected
    for client in Client.eachClient() do
        if client.seen >= CLIENT_TIMEOUT_SECONDS then
            client.close = true
            print("Client timed out")
        end
    end


    Client.closePending()
end
