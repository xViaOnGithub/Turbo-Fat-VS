local privateMeta = require("src.puzzle.src.GameState.ActivePiece.init")

local horizontalMovement = require("src.puzzle.src.GameState.ActivePiece.horizontal_movement")
local verticalMovement = require("src.puzzle.src.GameState.ActivePiece.vertical_movement")
local rotation = require("src.puzzle.src.GameState.ActivePiece.rotation")
local lock = require("src.puzzle.src.GameState.ActivePiece.lock")

return function(config, playfield, pieceType)
    local self = setmetatable({
            shape       = 1,
            row         = 1, -- Set in prespawn
            column      = 1, -- Set in prespawn

            -- Owned by Piece:_resetUpwardKicksIfLowestRowSoFar()
            furthestRow  = 0, -- The highest row number (lowest on the board) the piece has ended a step on. upwardKicks is reset whenever it increases.

            -- TODO: This should be in the rotation script!
            upwardKicks  = 0, -- Counts up every time a successful rotation kick moves the piece upwards. Reset when the piece moves further down than it has before. TODO: Should be in rotation script, and should count down

            -- Pointers
            playfield = playfield, -- TODO: Have this be used instead of GameState for all cell operations
            config = config, -- DEBT: Sometimes config is passed into functions, sometimes it is stored in object creation and objects reference their own pointers to it; Since config is static (usually) it should always use a reference made on creation, like this one
            ["type"] = pieceType, -- Private data of it's PieceType

            -- Pre-Spawn
            spawnWarmup = config.preSpawnDurationSeconds, -- A timer when in pre-spawn, deleted upon spawning -- TODO: give name that indicate it's a timer or flag
            preSpawnSkipDebounceLock = false,

            firstStepTaken = false,
        }, privateMeta)

    -- Initialize lock first; Movement scripts below rely on it
    self.lock = lock.initialize(self)

    -- Movement scripts
    self.horizontalMovement = horizontalMovement.initialize(self)
    self.verticalMovement = verticalMovement.initialize(self)
    self.rotation = rotation.initialize(self)

    return self
end