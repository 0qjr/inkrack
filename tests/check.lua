local check = {}

function check.equal(actual, expected)
    if actual ~= expected then
        error(('expected %s, got %s'):format(tostring(expected), tostring(actual)), 2)
    end
end

function check.near(actual, expected)
    if math.abs(actual - expected) > 0.000001 then
        error(('expected about %s, got %s'):format(expected, actual), 2)
    end
end

return check
