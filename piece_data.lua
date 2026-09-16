local LuaFat = require("luafat.init") -- TODO: "LuaFat" is not a class, so it should start with a lowercase letter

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


---------------
--  FLAVORS  --
---------------

local flavors = {
    strawberry = LuaFat.newFlavor(false),
    chocolate = LuaFat.newFlavor(false),
    cream = LuaFat.newFlavor(false),
    bread = LuaFat.newFlavor(false)
}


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
    flavors.bread
)


pieces.U = LuaFat.newPiece(
    {
        {true, nil, true},
        {true, true, true},
    },
    kickTables.U,
    flavors.bread
)

-- TODO: Skip rotation here, make this it's only state
pieces.O = LuaFat.newPiece(
    {
        {true, true},
        {true, true},
    },
    nil,
    flavors.cream
)

pieces.V = LuaFat.newPiece(
    {
        {true, true, true},
        {nil,  nil,  true},
        {nil,  nil,  true},
    },
    kickTables.CKV,
    flavors.cream
)

pieces.Q = LuaFat.newPiece(
    {
        {true, true, true},
        {true, true},
    },
    kickTables.Q,
    flavors.chocolate
)

pieces.L = LuaFat.newPiece(
    {
        {nil, nil, true},
        {true, true, true},
    },
    kickTables.JLSZ,
    flavors.chocolate
)

pieces.P = LuaFat.newPiece(
    {
        {true, true, true},
        {nil,  true, true},
    },
    kickTables.P,
    flavors.strawberry
)

pieces.J = LuaFat.newPiece(
    {
        {true},
        {true, true, true},
    },
    kickTables.JLSZ,
    flavors.strawberry
)

-- TODO: S, Z, C, K 

return pieces