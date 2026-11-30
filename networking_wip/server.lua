local socket = require("socket")

-- Set up a TCP port
local server = socket.tcp() -- Create a TCP master object
server:bind("127.0.0.1", 40000) -- Bind to port 40000
server:settimeout(0) -- Non-blocking
server:listen(3) -- 3 max clients
-- if not server then error() end


--
-- Print the server's socket name
local serverName, serverPort = server:getsockname()
print(serverName .. ":" .. serverPort)


local clients = {}

while true do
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

    -- print(#clients .. " clients connected")


    -- Clients to disconnect and clean up
    -- Set this instead of closing sockets; It will be closed and cleaned up
    -- Key is the client's index in clients, value is true
    local pendingDisconnects = {}

    local readyRecieve, readySend, err = socket.select(clients, clients, 0)
    if err then
        -- print("Select error:" .. err)
    else
        for i,client in ipairs(readyRecieve) do
            local line, err = client:receive() -- Wait for the client to send something, recieve until end of line (\n)
            if err == "closed" then
                print("Closed")
                pendingDisconnects[i] = true
            elseif err then
                print("Recieving error: ".. err)
            else
                print("Recieved: " .. line)
            end
        end

        for _,client in ipairs(readySend) do
            -- TODO
        end
    end

    -- TODO: Send (recieve?) pings to catch sudden disconnections

    -- Clean up closed clients
    -- FIXME: Doesn't catch unannounced disconnections
    for i = #clients, 1, -1 do
        if pendingDisconnects[i] then
            -- Clean up this client
            -- TODO: Add some sort of callback to clean up client data in other places
            clients[i]:close()
            table.remove(clients, i)
        end
    end
end
