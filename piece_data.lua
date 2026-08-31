local LuaFat = require("luafat.init")

-------------------
--  KICK TABLES  --
-------------------

local kickTables = {}


-- TODO: Needs to be tested for accuracy
kickTables.T = LuaFat.newKickTable({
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
kickTables.U = LuaFat.newKickTable({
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
kickTables.Q = LuaFat.newKickTable({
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
kickTables.P = LuaFat.newKickTable({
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
kickTables.JLSZ = LuaFat.newKickTable({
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
kickTables.I = LuaFat.newKickTable({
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
kickTables.CKV = LuaFat.newKickTable({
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


-------------------
--  PIECE TYPES  --
-------------------

local pieces = {}


pieces.T = LuaFat.newPiece(
    {
        {nil,  true},
        {true, true, true},
    },
    kickTables.T,
    "bread"
)


pieces.U = LuaFat.newPiece(
    {
        {true, nil, true},
        {true, true, true},
    },
    kickTables.U,
    "bread"
)

-- TODO: Skip rotation here, make this it's only state
pieces.O = LuaFat.newPiece(
    {
        {true, true},
        {true, true},
    },
    nil,
    "cream"
)

pieces.V = LuaFat.newPiece(
    {
        {true, true, true},
        {nil,  nil,  true},
        {nil,  nil,  true},
    },
    kickTables.CKV,
    "cream"
)

pieces.Q = LuaFat.newPiece(
    {
        {true, true, true},
        {true, true},
    },
    kickTables.Q,
    "chocolate"
)

pieces.L = LuaFat.newPiece(
    {
        {nil, nil, true},
        {true, true, true},
    },
    kickTables.JLSZ,
    "chocolate"
)

pieces.P = LuaFat.newPiece(
    {
        {true, true, true},
        {nil,  true, true},
    },
    kickTables.P,
    "strawberry"
)

pieces.J = LuaFat.newPiece(
    {
        {true},
        {true, true, true},
    },
    kickTables.JLSZ,
    "strawberry"
)

-- TODO: S, Z, C, K 

return pieces