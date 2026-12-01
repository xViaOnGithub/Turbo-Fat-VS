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
    connection = nil,
    seen = 0, -- How long it has been since the last communication with the client
}
Client.__index = Client


function Client.new(connection)
    local self = setmetatable({
        connection = connection,
        incoming = false,
        canSend = false,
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


function Client.closePending()
    
end


function Client.updateSendRecieveStatus()
    local connections = {} -- All client's connections (for socket.select)
    local clientFromConnection = {}

    for client in Client.eachClient() do
        local connection = client.connection
        table.insert(connections, connection)
        clientFromConnection[connection] = client

        -- Reset flags
        client.incoming, client.canSend = false, false
    end


    -- Get arrays of connections that can be read and written
    local readable, writable = socket.select(connections, connections, 0)

    -- Flag clients with incoming messages with canRecieve
    for _,connection in ipairs(readable) do
        clientFromConnection[connection].incoming = true
    end

    -- Flag clients that cna be sent to immeadiately with canSend
    for _,connection in ipairs(writable) do
        clientFromConnection[connection].canSend = true
    end
end
--#endregion



-- Metadata of how long it's been since a client has communicated with the server (or vise versa)
local lastCommunication = setmetatable({}, {__mode="k"})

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


    for client in Client.eachClient() do
        client.seen = client.seen + dt
    end

    --[[
    -- Print how many clients are connected
    local count = 0
    for _ in Client.eachClient() do
        count = count + 1
    end
    print(count .. " clients connected")
    --]]

    Client.updateSendRecieveStatus()
    for client in Client.eachClient() do
        if client.incoming then
            local line, err = client.connection:receive() -- Wait for the client to send something, recieve until end of line (\n)
            if err == "closed" then
                -- Client has disconnected (but has announced it)
                print("Client disconnected gracefully")
                client.close = true
            else
                lastCommunication[client] = 0 -- Client responded, reset timeout clock
                if err then
                    print("Recieve error: ".. err)
                else
                    print("Recieved: " .. line)
                end
            end
        end

        --[[
        if client.canSend then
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


    -- Clean up closed clients
    for client in Client.eachClient() do
        if client.close then
            -- Clean up this client
            -- TODO: Add some sort of callback to clean up client data in other places
            client.connection:close()
            clients[client] = nil -- Destroy this Client
            print("Closing connection with client")
        end
    end
end
