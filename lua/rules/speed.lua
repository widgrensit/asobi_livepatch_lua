-- Speed: the faster you answer, the more it's worth. Watch scores that were
-- flat start rewarding quick answers the moment this patch lands.
return {
    name = "Speed bonus",
    score = function(is_correct, secs_left, streak)
        if is_correct then
            return 50 + secs_left * 10
        end
        return 0
    end
}
