function agent = trainTicTacToeAgent()
    rng(0,"twister");

    % Observation: 9 cells, values in {-1,0,1}
    obsInfo = rlNumericSpec([9 1], ...
        LowerLimit=-1, UpperLimit=1);
    obsInfo.Name = "board";

    % Action: choose one of the 9 cells
    actInfo = rlFiniteSetSpec({1;2;3;4;5;6;7;8;9});
    actInfo.Name = "cell";

    % Custom environment
    env = rlFunctionEnv(obsInfo, actInfo, @tttStep, @tttReset);

    % DQN agent
    agentOpts = rlDQNAgentOptions( ...
        UseDoubleDQN=true, ...
        MiniBatchSize=64, ...
        TargetSmoothFactor=1e-2, ...
        DiscountFactor=0.99, ...
        ExperienceBufferLength=20000);

    agentOpts.EpsilonGreedyExploration.Epsilon = 0.9;
    agentOpts.EpsilonGreedyExploration.EpsilonDecay = 1e-4;
    agentOpts.EpsilonGreedyExploration.EpsilonMin = 0.01;

    initOpts = rlAgentInitializationOptions(NumHiddenUnit=64);

    agent = rlDQNAgent(obsInfo, actInfo, initOpts, agentOpts);

    trainOpts = rlTrainingOptions( ...
    MaxEpisodes=15000, ...
    MaxStepsPerEpisode=5, ...
    ScoreAveragingWindowLength=200, ...
    Verbose=true, ...
    Plots="training-progress", ...
    SaveAgentCriteria="EpisodeFrequency", ...
    SaveAgentValue=25, ...
    SaveAgentDirectory="checkpoints_tictactoe");

    trainingStats = train(agent, env, trainOpts);

    % Turn off exploration for gameplay
    agent.UseExplorationPolicy = false;

    save("ticTacToeAgent_hard.mat","agent","trainingStats");
end


function [obs, info] = tttReset()
    % Board is always from the AGENT perspective:
    %  +1 = agent move
    %  -1 = opponent move
    %   0 = empty
    info.Board = zeros(3,3);

    % Randomize who starts
    if rand < 0.5
        % Opponent starts
        move = randomLegalMove(info.Board);
        [r,c] = cellToRC(move);
        info.Board(r,c) = -1;
    end

    obs = reshape(info.Board.', 9, 1);
end


function [nextObs, reward, isDone, info] = tttStep(action, info)
    if iscell(action)
        action = action{1};
    end

    board = info.Board;
    [r,c] = cellToRC(action);

    % Illegal move
    if board(r,c) ~= 0
        reward = -10;
        isDone = true;
        info.Board = board;
        nextObs = reshape(board.', 9, 1);
        return;
    end

    % Agent move
    board(r,c) = 1;

    result = checkBoard(board);
    if result == 1
        reward = 1;      % win
        isDone = true;
        info.Board = board;
        nextObs = reshape(board.', 9, 1);
        return;
    elseif result == 2
        reward = 0.25;   % draw
        isDone = true;
        info.Board = board;
        nextObs = reshape(board.', 9, 1);
        return;
    end

    % Opponent move
    oppMove = opponentPolicy(board);
    [r2,c2] = cellToRC(oppMove);
    board(r2,c2) = -1;

    result = checkBoard(board);
    if result == -1
        reward = -1;     % loss
        isDone = true;
    elseif result == 2
        reward = 0.25;   % draw
        isDone = true;
    else
        reward = 0;      % game continues
        isDone = false;
    end

    info.Board = board;
    nextObs = reshape(board.', 9, 1);
end


function move = opponentPolicy(board)
    % Start simple: random opponent
    move = randomLegalMove(board);

    % Later, make this stronger:
    % 1) win if possible
    % 2) block if needed
    % 3) take center
    % 4) take corner
    % 5) take side
end


function move = randomLegalMove(board)
    legal = [];
    for k = 1:9
        [r,c] = cellToRC(k);
        if board(r,c) == 0
            legal(end+1) = k; %#ok<AGROW>
        end
    end
    move = legal(randi(numel(legal)));
end


function [r,c] = cellToRC(cellNum)
    r = ceil(cellNum/3);
    c = mod(cellNum-1,3) + 1;
end


function result = checkBoard(board)
    lines = [sum(board,1), sum(board,2)', trace(board), trace(flipud(board))];

    if any(lines == 3)
        result = 1;      % agent wins
    elseif any(lines == -3)
        result = -1;     % opponent wins
    elseif all(board(:) ~= 0)
        result = 2;      % draw
    else
        result = 0;      % continue
    end
end
