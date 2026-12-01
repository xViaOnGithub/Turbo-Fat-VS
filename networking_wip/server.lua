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


local clients = {}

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
        local newClient, err = server:accept()
        if newClient then
            table.insert(clients, newClient)
        else
            -- print("accept error: " .. err)
            break
        end
    end


    for _,client in ipairs(clients) do
        lastCommunication[client] = (lastCommunication[client] or 0) + dt
    end


    -- print(#clients .. " clients connected")


    -- Clients to disconnect and clean up
    -- Set this instead of closing sockets; It will be closed and cleaned up
    -- Key is the client's index in clients, value is true
    local pendingDisconnects = {}

    local readyRecieve, readySend, err = socket.select(clients, clients, 0)
    if err then
        -- print("Select error:" .. err)
    else
        for _,client in ipairs(readyRecieve) do
            local line, err = client:receive() -- Wait for the client to send something, recieve until end of line (\n)
            if err == "closed" then
                -- Client has disconnected (but has announced it)
                -- TODO: Check LuaSocket docs to see if there is a callback for graceful disconnections
                print("Client disconnected gracefully")
                pendingDisconnects[client] = true
            else
                lastCommunication[client] = 0 -- Client responded, reset timeout clock
                if err then
                    print("Recieve error: ".. err)
                else
                    print("Recieved: " .. line)
                end
            end
        end

        for _,client in ipairs(readySend) do
            -- TODO
        end
    end



    -- Mark clients that have not communicated within the timeout for disconnection (to catch unannounced disconnects)  
    -- TODO: Regular pings to prevent idle clients from being disconnected
    for _,client in ipairs(clients) do
        if lastCommunication[client] >= CLIENT_TIMEOUT_SECONDS then
            pendingDisconnects[client] = true
            print("Client timed out")
        end
    end


    -- Clean up closed clients
    for i = #clients, 1, -1 do
        local client = clients[i]
        if pendingDisconnects[client] then
            -- Clean up this client
            -- TODO: Add some sort of callback to clean up client data in other places
            client:close()
            table.remove(clients, i)
            print("Closing connection with client")
        end
    end
end
