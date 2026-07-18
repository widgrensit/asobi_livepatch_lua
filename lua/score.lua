-- score.lua - the live-patchable scoring rule. Swap this file with ../patch.sh
-- while a match is running; Asobi hot-reloads it into the running match on the
-- next tick. Returns a table so match.lua can compare rule.name and announce the
-- change. This copy is the "flat" rule; rules/ holds the alternatives.
return {
    name = "Flat 100",
    score = function(is_correct, secs_left, streak)
        if is_correct then
            return 100
        end
        return 0
    end
}
