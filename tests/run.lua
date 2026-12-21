package.path = './?.lua;' .. package.path

local SUITES = {
    'machine_test', 'actions_test', 'placement_test', 'locales_test', 'motion_test', 'mirror_test',
    'server_test',
}
local passed, failed = 0, 0

for _, suite in ipairs(SUITES) do
    local names, tests = {}, require('tests.' .. suite)
    for name in pairs(tests) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local isPassed, message = xpcall(tests[name], debug.traceback)
        if isPassed then
            passed = passed + 1
        else
            failed = failed + 1
            print(('FAILED %s: %s\n%s'):format(suite, name, message))
        end
    end
end

print(('%d passed, %d failed'):format(passed, failed))
if failed > 0 then
    error('some tests failed', 0)
end
