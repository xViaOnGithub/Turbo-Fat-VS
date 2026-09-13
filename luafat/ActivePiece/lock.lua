-- TODO: Have actions count down instead of up

local T = {}
T.__index = T


----------------
--  INTERNAL  --
----------------


------------------------------
--  FOR USE IN ActivePiece  --
------------------------------

function T.new(piece)
    local self = setmetatable({
        piece = piece,
        config = piece.config,
        manual = false
    }, T)
    self:reset() -- Initializes self.actions, self.timer
    return self
end

function T:isLocked()
    return self.manual or self.timer <= 0 or self.actions >= self.config.lockActions
end

-- -------------------------------------------
-- --  FOR USE IN ActivePiece's subscripts  --
-- -------------------------------------------
-- TODO: Move uses of these out of ActivePiece and into other scripts in the folder
-- TODO: Should this be a seprate table? eg. lockController

-- Reset the lock timer, and add one lock action, returns whether it is locked
function T:action(count)
    self.actions = self.actions + (count or 1)
    self.timer = self.config.lockTimerSeconds
    return self:isLocked()
end

function T:reset()
    self.actions = 0
    self.timer   = self.config.lockTimerSeconds
end

function T:setManual()
    self.manual = true
end

function T:tickTimer(dt)
    self.timer = self.timer - dt
end

---

return T