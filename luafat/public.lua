-- Key is the exposed table, value is coresponing private table
-- TODO: Could use a better name
-- In a function of public: local private = THIS_TABLE[public]

return setmetatable({}, { __mode = "k" })