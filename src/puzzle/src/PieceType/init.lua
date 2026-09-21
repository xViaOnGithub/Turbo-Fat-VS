local PieceType = {}
PieceType.__index = PieceType

-- Create an array of column/row pairs of every unit of a given shape index.
-- position defaults to 1, 1
-- TODO: Would it be better to pre-generate these on creation? Note that if it is, the public version of this will need to somehow restrict access or work differently entirely
-- TODO: Error if invalid shape index
function PieceType:getUnits(shapeIndex, columnPosition, rowPosition)
    local units = {}

    local co = (columnPosition or 1) - 1
    local ro = (rowPosition or 1) - 1

    for rk, rv in pairs(self.shapes[shapeIndex]) do
        for ck, _ in pairs(rv) do
            -- Create a pairing for each unit, regardless of it's truthiness. 
            table.insert(units, {
                column = ck + co,
                row    = rk + ro
            })
        end
    end

    return units
end

-- TODO: Should this skip adding duplicate kicks?
-- TODO: Would it be better to pre-generate these on creation?
function PieceType:getKicks(before, after)
    -- Fallback kicks for no kick table
    if not self.kickTable then
        return {{column=0,row=0}}
    end

    local kicks = {}
    local anyShapesMatch

    for _, v in pairs(self.kickTable.kicks) do
        local shapeMatch

        -- Check all the valid shape transitions until it finds one that matches, then set a flag
        for _, v2 in pairs(v.shapes) do
            if (v2.before == before) and (v2.after == after) then
                shapeMatch = 1
                break
            elseif v2.reversible and (v2.before == after) and (v2.after == before) then
                shapeMatch = -1
                break
            end
        end

        if shapeMatch then
            anyShapesMatch = true
            -- TODO: An option to disable implied 0,0 kick
            table.insert(kicks, {column=0,row=0}) -- Implied check of current position
            for _, offset in pairs(v.offsets) do
                table.insert(kicks, {
                        column = (offset.column or 0) * shapeMatch,
                        row = (offset.row or 0) * shapeMatch
                })
            end
        end
    end

    -- Fallback to current position if there's no kicks this rotation
    -- TODO: An option to disable implied 0,0 kick
    if not anyShapesMatch then
        return {{column = 0, row = 0}}
    end

    return kicks
end

-- TODO Similar to it's public counterpart, combine them?
function PieceType:getFlavor()
    return self.flavor
end


return PieceType