local Server = require("lib.network.src.Server")
local Client = require("lib.network.src.Client")


local T = {
    newServer = Server.new,
    newClient = Client.new
}


return T