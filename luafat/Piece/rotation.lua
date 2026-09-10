-- local pulse = require("luafat.pulse")

local T = {}
T.__index = T

----------------
--  INTERNAL  --
----------------


------------------------
--  FOR USE IN Piece  --
------------------------

function T.new(piece)
    return setmetatable({
            piece = piece
    }, T)
end

--[[ TODO LIST
- should handle inputs on it's own
- should just take config, inputs, and maybe dt
- needs flip rollback (window equivalent to 7ish frames at 60fps, also needs to be configurable)
]]
function T:step(rotatePress, reverseRotatePress, flipRotatePress)
    local piece = self.piece

    if flipRotatePress or (rotatePress and reverseRotatePress) then
        piece:rotate("flip")
    elseif rotatePress then
        piece:rotate(1) -- Usually clockwise
    elseif reverseRotatePress then
        piece:rotate(-1) -- Usually counter-clockwise
    end
end

return T