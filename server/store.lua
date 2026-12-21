local store = {}

local SAVE_QUERY = [[
    UPDATE inkrack_printers
    SET cash = ?, heat = ?, ink = ?, paper = ?, speed = ?, cooling = ?, capacity = ?, silencer = ?
    WHERE id = ?
]]
local INSERT_QUERY = [[
    INSERT INTO inkrack_printers
        (owner, x, y, z, heading, cash, heat, ink, paper, speed, cooling, capacity, silencer)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
]]

local function listState(state)
    local levels = state.upgrades
    return state.cash, state.heat, state.ink, state.paper,
        levels.speed, levels.cooling, levels.capacity, levels.silencer
end

function store.loadAll()
    return MySQL.query.await('SELECT * FROM inkrack_printers')
end

function store.insert(owner, position, state)
    return MySQL.insert.await(INSERT_QUERY, {
        owner, position.x, position.y, position.z, position.heading, listState(state),
    })
end

function store.save(printers)
    local rows = {}
    for _, printer in ipairs(printers) do
        local row = { listState(printer.state) }
        row[#row + 1] = printer.id
        rows[#rows + 1] = row
    end
    if #rows > 0 then
        MySQL.prepare(SAVE_QUERY, rows)
    end
end

function store.delete(id)
    MySQL.update('DELETE FROM inkrack_printers WHERE id = ?', { id })
end

return store
