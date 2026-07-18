-- match.lua - "Live Patch": a party trivia game that shows off Asobi's
-- restart-free hot-reload. The SCORING RULE lives in score.lua, required below.
-- Swap score.lua while a match is running (see ../patch.sh) and Asobi reloads it
-- into the running match on the next tick - same players, same scores so far,
-- nobody reconnected. tick() notices its own code changed and broadcasts a
-- "patched" event so clients can show the moment.

match_size = 1
max_players = 8
strategy = "fill"

local rule = require("score")

local QUESTION_TICKS = 120
local REVEAL_TICKS = 40

local questions = {
    {
        q = "Asobi runs your game logic in which embedded language?",
        options = {"Python", "JavaScript", "Lua", "Wren"},
        answer = 3
    },
    {
        q = "What does an OTP supervisor do when a child process crashes?",
        options = {"Emails you", "Restarts it", "Ignores it", "Halts the VM"},
        answer = 2
    },
    {
        q = "How many players does this match need to start?",
        options = {"1", "4", "16", "100"},
        answer = 1
    },
    {
        q = "What survives an Asobi hot-reload?",
        options = {"Nothing", "Only config", "In-flight match state", "Just the logs"},
        answer = 3
    }
}

local function secs_left(state)
    return math.max(0, math.ceil((QUESTION_TICKS - state.elapsed) / 10))
end

function init(config)
    return {
        players = {},
        qi = 1,
        phase = "playing",
        elapsed = 0,
        rule = rule.name
    }
end

function join(player_id, state)
    state.players[player_id] = {
        name = player_id,
        score = 0,
        streak = 0,
        answered = false,
        last = nil
    }
    game.broadcast("rule", { rule = rule.name })
    return state
end

function leave(player_id, state)
    state.players[player_id] = nil
    return state
end

function handle_input(player_id, input, state)
    if state.phase ~= "playing" then
        return state
    end
    local p = state.players[player_id]
    if not p or p.answered or not input then
        return state
    end

    local choice = input.answer
    if type(choice) ~= "number" then
        return state
    end

    local is_correct = choice == questions[state.qi].answer
    p.answered = true
    p.last = choice
    if is_correct then
        p.streak = p.streak + 1
    else
        p.streak = 0
    end
    p.score = p.score + rule.score(is_correct, secs_left(state), p.streak)
    return state
end

function tick(state)
    -- The running match noticed its own code was hot-reloaded: announce it.
    if rule.name ~= state.rule then
        state.rule = rule.name
        game.broadcast("patched", { rule = rule.name })
    end

    state.elapsed = state.elapsed + 1

    if state.phase == "playing" and state.elapsed >= QUESTION_TICKS then
        state.phase = "reveal"
        state.elapsed = 0
        game.broadcast("reveal", { answer = questions[state.qi].answer })
    elseif state.phase == "reveal" and state.elapsed >= REVEAL_TICKS then
        state.phase = "playing"
        state.elapsed = 0
        state.qi = (state.qi % #questions) + 1
        for _, p in pairs(state.players) do
            p.answered = false
            p.last = nil
        end
        game.broadcast("question", { qi = state.qi })
    end
    return state
end

function get_state(player_id, state)
    local q = questions[state.qi]
    local scores = {}
    for id, p in pairs(state.players) do
        scores[id] = { score = p.score, streak = p.streak, answered = p.answered }
    end
    local view = {
        phase = state.phase,
        rule = state.rule,
        qi = state.qi,
        question = q.q,
        options = q.options,
        secs_left = secs_left(state),
        scores = scores
    }
    if state.phase == "reveal" then
        view.answer = q.answer
    end
    return view
end
