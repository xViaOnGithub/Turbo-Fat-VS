local serverName = "127.0.0.1"
local serverPort = 40000

------------

local socket = require("socket")

local client = socket.tcp()
local success, errorcode = client:connect(serverName, serverPort)

if success then
    print("Connection success!")
    client:send((... or "(No input)") .. "\n")
else
    print("Connection failed: " .. errorcode)
end

-- Hang
while true do end