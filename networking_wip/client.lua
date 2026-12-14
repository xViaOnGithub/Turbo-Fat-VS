local serverName = "127.0.0.1"
local serverPort = 40000

------------

local socket = require("socket")

local client = socket.tcp()
local success, errorcode = client:connect(serverName, serverPort)

-- Non-blocking
client:settimeout(0)


---Blocks for the specified amount of seconds
---@param seconds number Should be greater then 0
local function sleep(seconds)
    local endTime = os.clock() + (seconds or 0)
    while os.clock() <= endTime do end
end


if success then
    print("Connection success!")
    -- client:send((... or "(No input)") .. "\n")

    -- Periodically send messages to server each second
    local i = 0
    while true do
        sleep(1) -- TODO: Remove this
        client:send(i.."\n")


        local message, err = client:receive()
        if message then
            print("Message from server: " .. message)
        elseif err ~= "timeout" then
            error(err)
        end

        i = i + 1
    end
else
    print("Connection failed: " .. errorcode)
end

-- Hang
while true do end