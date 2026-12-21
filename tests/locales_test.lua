local check = require 'tests.check'
local tests = {}

local function readFile(path)
    local file = assert(io.open(path, 'r'))
    local content = file:read('a')
    file:close()
    return content
end

local function readMessages(language)
    local messages = {}
    for key, text in readFile(('locales/%s.json'):format(language)):gmatch('"([%w_]+)": "(.-)"') do
        messages[key] = text
    end
    return messages
end

function tests.both_languages_have_the_same_messages()
    local english, french = readMessages('en'), readMessages('fr')
    for key, text in pairs(english) do
        assert(french[key], key)
        check.equal(select(2, text:gsub('%%s', '')), select(2, french[key]:gsub('%%s', '')))
    end
    for key in pairs(french) do
        assert(english[key], key)
    end
end

function tests.every_message_used_exists()
    local messages = readMessages('en')
    local sources = {
        'client/main.lua', 'client/placement.lua', 'server/main.lua',
    }
    for _, path in ipairs(sources) do
        for key in readFile(path):gmatch("locale%('([%w_]+)'") do
            assert(messages[key], key)
        end
    end
    for _, path in ipairs({ 'server/main.lua', 'server/actions.lua', 'server/placement.lua' }) do
        for key in readFile(path):gmatch("return %a+, '([%w_]+)'") do
            assert(messages[key], key)
        end
    end
    for key in readFile('web/index.html'):gmatch('data%-text="([%w_]+)"') do
        assert(messages[key], key)
    end
    for key in readFile('client/display.lua'):gmatch("'(status_%a+)'") do
        assert(messages[key], key)
    end
    for key in readFile('web/screen.js'):gmatch('"(status_%a+)"') do
        assert(messages[key], key)
    end
end

return tests
