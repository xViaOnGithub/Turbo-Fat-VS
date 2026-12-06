local socket = require("socket")
local config = require("config")


local server

-----------------------------
-- Client CLASS DEFINITION --
-----------------------------
--#region Client class definition

---Clients are automatically stored here as keys
---This is the only strong place Clients should be stored, so removing them from this table can destroy it
local clients = {}

local Client = {
    close = false, -- Set true to disconnect the client
    connection = nil, -- socket TCP client object
    seen = 0, -- How long it has been since the last communication with the client
}
Client.__index = Client

---------------
-- FUNCTIONS --
---------------
--#region PRIVATE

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

---Accepts incoming clients
function Client.accept()
    -- Attempt to accept clients until it fails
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
end
--#endregion
--#region PUBLIC

---TODO Assumes global "server"
---TODO: Return success
---TODO: Fail/retry if it binds to the wrong port
---TODO: Make more portable by making config stuff be args here
function Client.initializeServer()
    if server then error("server has already been initialized", 2) end

    -- Set up a TCP port
    server = socket.tcp() -- Create a TCP master object
    -- FIXME: Sometimes binds to the wrong port. Might be a result of the port being used by something else?
    server:bind(config.SERVER_ADDRESS, config.SERVER_PORT)
    server:settimeout(0) -- Non-blocking
    server:listen(3) -- 3 max clients
    -- if not server then error() end



    -- Print the server's socket name
    local serverName, serverPort = server:getsockname()
    print(serverName .. ":" .. serverPort)

    return server
end


---TODO Have it error if you try to run it without running Client.initializeServer first
---TODO Should this really be part of Client...?
---Accepts new clients, sends/recieves messages, and handles disconnections
function Client.step(dt)
    Client.accept()
    --#region Update all clients
    for client in Client.eachClient() do
        client:update(dt)
    end
    --#endregion
    Client.closePending()
end


--#endregion
-------------
-- METHODS --
-------------
--#region PRIVATE

---
function Client:update(dt)
    local connection = self.connection

    -- Increase the timeout timer
    self.seen = self.seen + dt

    -- Get whether this client can be read from or written to
    local readable, writable, selectErr = socket.select({connection}, {connection}, 0) -- Non-blocking
    readable = #readable > 0
    writable = #writable > 0

    if readable then
        local line, err = connection:receive() -- Wait for the client to send something, recieve until end of line (\n)
        if err == "closed" then
            -- Client has disconnected (but has announced it)
            print("Client disconnected gracefully")
            self.close = true
            return
        else
            -- Got response from client

            -- Reset timeout timer
            -- Should recieving errors still reset this?
            self.seen = 0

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

    -- Mark as closed if timed-out
    if self.seen >= config.CLIENT_TIMEOUT_SECONDS then
        self.close = true
        print("Client timed out")
        return
    end
end

--#endregion


--#endregion

---------------
-- MAIN LOOP --
---------------

Client.initializeServer()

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

    --[[
    -- Print how many clients are connected
    local count = 0
    for _ in Client.eachClient() do
        count = count + 1
    end
    print(count .. " clients connected")
    --]]

    Client.step(dt)
end
