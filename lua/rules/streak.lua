-- Streak: consecutive correct answers multiply. Patch this in and a player on a
-- hot streak pulls away - live, without the match restarting.
return {
    name = "Streak multiplier",
    score = function(is_correct, secs_left, streak)
        if is_correct then
            return 100 * streak
        end
        return 0
    end
}
