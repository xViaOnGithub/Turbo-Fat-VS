local socket = require("socket")

-- Set up a TCP port
local server = socket.tcp() -- Create a TCP master object
server:bind("127.0.0.1", 40000) -- Bind to port 40000
-- server:settimeout(0)
server:listen(3) -- 3 max clients
-- if not server then error() end


--[[
-- Print the server's socket name
local serverName, serverPort = server:getsockname()
print(serverName .. ":" .. serverPort)
]]

--local clients = {}

while true do
    print("Waiting for a client...")
    local client = server:accept()

    print("Client connected! Waiting for it to send something...")
    local line, err = client:receive() -- Wait for the client to send something, recieve until end of line (\n)
    if err then
        print("Recieving error: ".. err)
    else
        print("Recieved: " .. line)
    end

    print("Disconnecting client...\n")
    client:close()
end
