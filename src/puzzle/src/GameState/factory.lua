local bridge = require("src.puzzle.src.utils.bridge") -- TODO: Change how this module works

local privateMeta = require("src.puzzle.src.GameState.init")
local publicMeta = require("src.puzzle.src.GameState.public")

local newPlayfield = require("src.puzzle.src.GameState.Playfield.factory")


-- TODO: Makea sort of object for this (or maybe just for some of these?) called a SpeedRule that can be passed into a GameState by external scripts to change the speed mid-game
-- TODO: Should Piece be reading config directly from it's parent GameState like it is right now...?
-- TODO: Decide on defualt values, and tweak the test game instead of the default values when debugging
local DEFAULT_CONFIG = {
    maxUpwardKicks = 3, -- Must be whole number
    rotateFlipComboWindowSeconds = 0.12, -- How long the player has to flip the piece by pressing rotate and rotate reverse at the same time. Number above zero, ~0.1166 in Turbo Fat
    comboDurationPlacedPieces = 2, -- How many pieces can be placed without clearing a line of making a box before a combo is broken 

    -- Locking
    lockTimerSeconds = 1, -- number
    lockActions = 15, -- Turbo Fat tweaks this based on level speed, and 15 is the standard for that other game

    -- Speed
    fallRateSeconds = 1, -- Positive number above 0, or false to disable gravity (TODO), or true for instant gravity (TODO)
    fallPostSquishDelaySeconds = 1.5,
    moveRepeatDelaySeconds = 0.35, -- How long a direction needs to be held until it starts repeating the movement. False to skip the initial delay
    moveRepeatRateSeconds = 0.04, -- How often to move when a driection is held down. False to disable subsequent repeats after initial repeat.
    moveRepeatDistance = 1, -- Distance in units to move the piece on a repeat
    softDropRepeatDelaySeconds = 0.35,
    softDropRepeatRateSeconds = 0.04,
    softDropRepeatPostSquishDelaySeconds = 0.35,
    preSpawnDurationSeconds = 1 -- Number, at least 0 (0 would run pre-spawn movement once and then immeadiately begin regular movement)
}
DEFAULT_CONFIG.__index = DEFAULT_CONFIG


return function (pieceTypes, config)
    local private = setmetatable({
        pieceTypes = pieceTypes,
        config = setmetatable(config or {}, DEFAULT_CONFIG),

        -- Callbacks
        placeCallbacks = {},
        topOutCallbacks = {},

        garbageQueue = {}, -- Index is the column, key is how much garbage
    }, privateMeta)
    private.playfield = newPlayfield(private)

    private:placeholderNewBag() -- Creates self.bag and self.bagEntryCounter. TODO: Is this how this shoud be done?


    local public = bridge.createPublic(private, publicMeta)
    private.public = public

    return private, public
end