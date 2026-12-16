local Server = require("lib.network.Server")
local Client = require("lib.network.Client")


local T = {
    newServer = Server.new,
    newClient = Client.new
}


return T