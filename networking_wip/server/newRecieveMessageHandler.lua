local function handleReceived(client)
    local receieved = {}
    local complete = false
    while true do
        -- Wait for the next call.
        -- Return the table of all previous messages if the last message was "_END"
        local newMessage = tostring(coroutine.yield((complete and receieved) or nil))

        -- If the message was completed during the last call, start a new table
        if complete then
            receieved = {}
        end

        -- Check if this message completes it
        complete = newMessage == "_END"

        -- If the message is not complete yet, 
        if not complete then
            table.insert(receieved, newMessage)
        end
    end
end

return function()
    return coroutine.wrap(handleReceived)
end