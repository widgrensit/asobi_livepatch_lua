-- Flat: every correct answer is worth the same. The starting rule.
return {
    name = "Flat 100",
    score = function(is_correct, secs_left, streak)
        if is_correct then
            return 100
        end
        return 0
    end
}
