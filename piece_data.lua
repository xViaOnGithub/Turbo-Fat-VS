-- TODO: Split this into 3 different Lua scripts, or perhaps even individual .json files?

local LuaFat = require("luafat.init") -- TODO: "LuaFat" is not a class, so it should start with a lowercase letter

local pieceData = {}
-------------------
--  KICK TABLES  --
-------------------

pieceData.kickTables = {}


-- TODO: Needs to be tested for accuracy
pieceData.kickTables.T = LuaFat.newKickTable({
    {
        shapes = {
            { before = 1, after = 2, reversible = true }
        },
        offsets = {
            { column = -1 },
            { column = -1, row = -1 },
            { row = 1 },
            { row = -1 }
        }
    },
    {
        shapes = {
            { before = 2, after = 3, reversible = true }
        },
        offsets = {
            { column = 1 },
            { column = 1, row = -1 },
            { row = -1 },
            { column = -1 }
        }
    },
    {
        shapes = {
            { before = 3, after = 4, reversible = true }
        },
        offsets = {
            { column = 1 },
            { column = 1, row = 1 },
            { row = 1 },
            { column = -1 }
        }
    },
    {
        shapes = {
            { before = 4, after = 1, reversible = true }
        },
        offsets = {
            { column = -1 },
            { column = -1, row = 1 },
            { row = -1 },
            { row = 1 }
        }
    },
    {
        shapes = {
            { before = 1, after = 3, reversible = true }
        },
        offsets = {
            { row = -1 }
        }
    },
    {
        shapes = {
            { before = 2, after = 4, reversible = true }
        },
        offsets = {
            { column = 1 }
        }
    }
})

-- TODO: Needs to be tested for accuracy
pieceData.kickTables.U = LuaFat.newKickTable({
        {
            shapes = {
                { before = 1, after = 2, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = -1 },
                { column = -1, row = -1 },
                { row = 1 },
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 3, reversible = true }
            },
            offsets = {
                { column = 1, row = -1 },
                { row = -1 },
                { column = 1 },
                { row = -2 },
                { column = 1, row = 1 }
            }
        },
        {
            shapes = {
                { before = 3, after = 4, reversible = true }
            },
            offsets = {
                { column = 1, row = 1 },
                { row = 1 },
                { column = 1 },
                { row = 2 },
                { column = 1, row = -1 }
            }
        },
        {
            shapes = {
                { before = 4, after = 1, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = -1 },
                { column = -1, row = 1 },
                { row = 1 },
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 1, after = 3, reversible = true }
            },
            offsets = {
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 4, reversible = true }
            },
            offsets = {
                { column = 1 }
            }
        }
    })

-- TODO: Needs to be tested for accuracy
pieceData.kickTables.Q = LuaFat.newKickTable({
        {
            shapes = {
                { before = 1, after = 2, reversible = true }
            },
            offsets = {
                { column = -1 },
                { column = -1, row = -1 },
                { row = -1 },
                { row = 1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 3, reversible = true }
            },
            offsets = {
                { row = -1 },
                { column = 1 },
                { column = 1, row = -1 },
                { row = 1 }
            }
        },
        {
            shapes = {
                { before = 3, after = 4, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = 1, row = 1 },
                { row = 1 },
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 4, after = 1, reversible = true }
            },
            offsets = {
                { row = 1 },
                { column = -1 },
                { column = -1, row = 1 },
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 1, after = 3, reversible = true }
            },
            offsets = {
                { row = -1 },
                { column = -1, row = -1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 4, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = 1, row = -1 }
            }
        }
    })

-- TODO: Needs to be tested for accuracy
pieceData.kickTables.P = LuaFat.newKickTable({
        {
            shapes = {
                { before = 1, after = 2, reversible = true }
            },
            offsets = {
                { row = -1 },
                { column = -1 },
                { column = -1, row = -1 },
                { row = 1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 3, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = 1, row = -1 },
                { row = -1 },
                { row = 1 }
            }
        },
        {
            shapes = {
                { before = 3, after = 4, reversible = true }
            },
            offsets = {
                { row = 1 },
                { column = 1 },
                { column = 1, row = 1 },
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 4, after = 1, reversible = true }
            },
            offsets = {
                { column = -1 },
                { column = -1, row = 1 },
                { row = 1 },
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 1, after = 3, reversible = true }
            },
            offsets = {
                { row = -1 },
                { column = 1, row = -1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 4, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = 1, row = 1 }
            }
        }
    })

-- TODO: Needs to be tested for accuracy
pieceData.kickTables.JLSZ = LuaFat.newKickTable({
        {
            shapes = {
                { before = 1, after = 2, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = -1 },
                { column = -1, row = -1 },
                { row = 1 },
                { row = -1 },
                { column = -1, row = 1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 3, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = 1, row = 1 },
                { column = 1, row = -1 },
                { row = -1 },
                { row = 1 },
                { column = -1 },
                { row = -2 },
                { column = 1, row = -2 }
            }
        },
        {
            shapes = {
                { before = 3, after = 4, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = 1, row = -1 },
                { column = 1, row = 1 },
                { row = -1 },
                { row = 1 },
                { column = -1 },
                { row = 2 },
                { column = 1, row = 2 }
            }
        },
        {
            shapes = {
                { before = 4, after = 1, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = -1 },
                { column = -1, row = 1 },
                { row = 1 },
                { row = -1 },
                { column = -1, row = -1 }
            }
        },
        {
            shapes = {
                { before = 1, after = 3, reversible = true }
            },
            offsets = {
                { row = -1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 4, reversible = true }
            },
            offsets = {
                { column = 1 }
            }
        }
    })

-- TODO: Needs to be tested for accuracy
pieceData.kickTables.I = LuaFat.newKickTable({
        {
            shapes = {
                { before = 1, after = 2, reversible = true }
            },
            offsets = {
                { column = -2 },
                { column = 1 },
                { column = -2, row = 1 },
                { column = 1,  row = -2 }
            }
        },
        {
            shapes = {
                { before = 2, after = 3, reversible = true }
            },
            offsets = {
                { column = -1 },
                { column = 2 },
                { column = -1, row = -2 },
                { column = 2,  row = 1 }
            }
        },
        {
            shapes = {
                { before = 3, after = 4, reversible = true }
            },
            offsets = {
                { column = 2 },
                { column = -1 },
                { column = 2,  row = -1 },
                { column = -1, row = 2 }
            }
        },
        {
            shapes = {
                { before = 4, after = 1, reversible = true }
            },
            offsets = {
                { column = 1 },
                { column = -2 },
                { column = 1,  row = 2 },
                { column = -2, row = -1 }
            }
        }
    })

-- TODO: Needs to be tested for accuracy
pieceData.kickTables.CKV = LuaFat.newKickTable({
        {
            shapes = {
                { before = 1, after = 2, reversible = true }
            },
            offsets = {
                { row = -1 },
                { row = 1 },
                { column = 1 },
                { column = -1 },
                { column = -1, row = 1 },
                { column = 1,  row = 1 }
            }
        },
        {
            shapes = {
                { before = 2, after = 3, reversible = true }
            },
            offsets = {
                { row = -1 },
                { row = 1 },
                { column = 1 },
                { column = -1 },
                { column = -1, row = 1 },
                { column = -1, row = -1 }
            }
        },
        {
            shapes = {
                { before = 3, after = 4, reversible = true }
            },
            offsets = {
                { row = 1 },
                { column = 1 },
                { column = -1 },
                { row = -1 },
                { column = 1,  row = -1 },
                { column = -1, row = -1 }
            }
        },
        {
            shapes = {
                { before = 4, after = 1, reversible = true }
            },
            offsets = {
                { row = 1 },
                { column = 1 },
                { column = -1 },
                { row = -1 },
                { column = 1, row = -1 },
                { column = 1, row = 1 }
            }
        }
    })

-- TODO: Domino kick table (isn't listed on the wiki)


---------------
--  FLAVORS  --
---------------

pieceData.flavors = {
    strawberry = LuaFat.newFlavor(false),
    chocolate = LuaFat.newFlavor(false),
    cream = LuaFat.newFlavor(false),
    bread = LuaFat.newFlavor(false)
}


-------------------
--  PIECE TYPES  --
-------------------

pieceData.pieceTypes = {}


pieceData.pieceTypes.T = LuaFat.newPiece(
    {
        {nil,  true},
        {true, true, true},
    },
    pieceData.kickTables.T,
    pieceData.flavors.bread
)


pieceData.pieceTypes.U = LuaFat.newPiece(
    {
        {true, nil, true},
        {true, true, true},
    },
    pieceData.kickTables.U,
    pieceData.flavors.bread
)

-- TODO: Skip rotation here, make this it's only state
pieceData.pieceTypes.O = LuaFat.newPiece(
    {
        {true, true},
        {true, true},
    },
    nil,
    pieceData.flavors.cream
)

pieceData.pieceTypes.V = LuaFat.newPiece(
    {
        {true, true, true},
        {nil,  nil,  true},
        {nil,  nil,  true},
    },
    pieceData.kickTables.CKV,
    pieceData.flavors.cream
)

pieceData.pieceTypes.Q = LuaFat.newPiece(
    {
        {true, true, true},
        {true, true},
    },
    pieceData.kickTables.Q,
    pieceData.flavors.chocolate
)

pieceData.pieceTypes.L = LuaFat.newPiece(
    {
        {nil, nil, true},
        {true, true, true},
    },
    pieceData.kickTables.JLSZ,
    pieceData.flavors.chocolate
)

pieceData.pieceTypes.P = LuaFat.newPiece(
    {
        {true, true, true},
        {nil,  true, true},
    },
    pieceData.kickTables.P,
    pieceData.flavors.strawberry
)

pieceData.pieceTypes.J = LuaFat.newPiece(
    {
        {true},
        {true, true, true},
    },
    pieceData.kickTables.JLSZ,
    pieceData.flavors.strawberry
)

-- TODO: S, Z, C, K 

return pieceData