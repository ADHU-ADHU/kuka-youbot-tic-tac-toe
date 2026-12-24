classdef YouBotGame < matlab.apps.AppBase

    % App Designer source export for the offline Tic_Tac_Toe model.
    % Open and start the supplied simulation before constructing the app.

    % Properties that correspond to app components
    properties (Access = public)
        UIFigure               matlab.ui.Figure
        statusLabel            matlab.ui.control.Label
        TurnLabel              matlab.ui.control.Label
        Lamp2_2                matlab.ui.control.Lamp
        Button_9               matlab.ui.control.Button
        Button_8               matlab.ui.control.Button
        Button_7               matlab.ui.control.Button
        Button_6               matlab.ui.control.Button
        Button_5               matlab.ui.control.Button
        Button_4               matlab.ui.control.Button
        Button_3               matlab.ui.control.Button
        Button_2               matlab.ui.control.Button
        ResetButton            matlab.ui.control.Button
        Button                 matlab.ui.control.Button
        WINNERLamp             matlab.ui.control.Lamp
        WINNERLampLabel        matlab.ui.control.Label
        ModeDropDown           matlab.ui.control.DropDown
        ModeDropDownLabel      matlab.ui.control.Label
        Player2EditField       matlab.ui.control.EditField
        Player2EditFieldLabel  matlab.ui.control.Label
        Player1EditField       matlab.ui.control.EditField
        Player1EditFieldLabel  matlab.ui.control.Label
    end

    properties (Access = private)
        Board (3,3) double = zeros(3,3)
        CurrentPlayer (1,1) double = 1
        GameOver (1,1) logical = false
        AIPlayer (1,1) double = 2
        RLAgent = []

        MoveWatcherTimer = []
        LastSequenceActive (1,1) double = 0

        % Simulink handshake variable names
        ModelName string = "Tic_Tac_Toe"
        ValidMoveBlockPath string = "Tic_Tac_Toe/ValidMoveCmd"
        MovePlayerBlockPath string = "Tic_Tac_Toe/MovePlayerID"
        MoveCellBlockPath   string = "Tic_Tac_Toe/MoveCellNum"
        SequenceVarName     string = "SequenceActive"
        SequenceDisplayBlockPath string = "Tic_Tac_Toe/SequenceActiveDisplay"
        PendingAIMove (1,1) logical = false

    end

    methods (Access = private)

        function handleHumanMove(app, cellNum)
            if app.GameOver
                return;
            end

            mode = app.ModeDropDown.Value;

            % Block human clicks when it is AI's turn
            if strcmp(mode,'Human vs AI') && app.CurrentPlayer == 2
                app.statusLabel.Text = "Waiting for AI";
                return;
            end

            if strcmp(mode,'AI vs Human') && app.CurrentPlayer == 1
                app.statusLabel.Text = "Waiting for AI";
                return;
            end

            if strcmp(mode,'AI vs AI')
                app.statusLabel.Text = "AI vs AI running";
                return;
            end

            playMove(app, cellNum);
        end

        function seq = readSequenceActiveFromModel(app)
            seq = 0;
            try
                ro = get_param(char(app.SequenceDisplayBlockPath), 'RuntimeObject');
                seq = double(ro.InputPort(1).Data);
            catch
                try
                    seq = double(evalin('base', char(app.SequenceVarName)));
                catch
                    seq = 0;
                end
            end
        end

        function watchForRobotDone(app)
            if app.GameOver
                return;
            end

            seq = readSequenceActiveFromModel(app);
            assignin('base', char(app.SequenceVarName), seq);

            if ~app.PendingAIMove
                return;
            end

            if seq ~= 0
                return;
            end

            % Robot is idle and an AI move is pending
            app.PendingAIMove = false;

            if strcmp(app.ModeDropDown.Value,'Human vs AI') && app.CurrentPlayer == 2
                app.statusLabel.Text = "Robot done -> AI move";
                runAIMove(app);

            elseif strcmp(app.ModeDropDown.Value,'AI vs Human') && app.CurrentPlayer == 1
                app.statusLabel.Text = "Robot done -> AI move";
                runAIMove(app);

            elseif strcmp(app.ModeDropDown.Value,'AI vs AI')
                app.statusLabel.Text = "Robot done -> next AI move";
                runAutoMode(app);
            end
        end

        function initSimulinkHandshake(app)
            set_param(char(app.ValidMoveBlockPath), 'Value', 'false');
            set_param(char(app.MovePlayerBlockPath), 'Value', '0');
            set_param(char(app.MoveCellBlockPath), 'Value', '0');

            assignin('base', char(app.SequenceVarName), 0);
        end

        function clearMoveCommand(app)
            set_param(char(app.ValidMoveBlockPath), 'Value', 'false');
        end

        function tf = canAcceptMove(app)
            try
                seq = readSequenceActiveFromModel(app);
                assignin('base', char(app.SequenceVarName), seq);
                tf = (seq == 0);
            catch
                tf = false;
                app.statusLabel.Text = "SequenceActive missing";
            end
        end

        function sendMoveToSimulink(app, playerID, cellNum)
            set_param(char(app.MovePlayerBlockPath), 'Value', num2str(double(playerID)));
            set_param(char(app.MoveCellBlockPath), 'Value', num2str(double(cellNum)));

            % lock app while robot is busy
            assignin('base', char(app.SequenceVarName), 1);
            app.LastSequenceActive = 1;

            % pulse ValidMoveCmd
            set_param(char(app.ValidMoveBlockPath), 'Value', 'true');
            drawnow;
            pause(0.10);
            set_param(char(app.ValidMoveBlockPath), 'Value', 'false');

            app.statusLabel.Text = "Sent P" + string(playerID) + " Cell " + string(cellNum);
        end
        function playMove(app, cellNum)
            if app.GameOver
                return;
            end

            if ~canAcceptMove(app)
                app.statusLabel.Text = "Waiting: SequenceActive ~= 0";
                return;
            end

            row = ceil(cellNum/3);
            col = mod(cellNum-1, 3) + 1;

            if app.Board(row,col) ~= 0
                return;
            end

            movedPlayer = app.CurrentPlayer;

            if app.CurrentPlayer == 1
                app.Board(row,col) = 1;

                switch cellNum
                    case 1, app.Button.Text   = "X"; app.Button.Enable   = "off";
                    case 2, app.Button_2.Text = "X"; app.Button_2.Enable = "off";
                    case 3, app.Button_3.Text = "X"; app.Button_3.Enable = "off";
                    case 4, app.Button_4.Text = "X"; app.Button_4.Enable = "off";
                    case 5, app.Button_5.Text = "X"; app.Button_5.Enable = "off";
                    case 6, app.Button_6.Text = "X"; app.Button_6.Enable = "off";
                    case 7, app.Button_7.Text = "X"; app.Button_7.Enable = "off";
                    case 8, app.Button_8.Text = "X"; app.Button_8.Enable = "off";
                    case 9, app.Button_9.Text = "X"; app.Button_9.Enable = "off";
                end

                p2 = getPlayerName(app,2);
                app.TurnLabel.Text = "Turn: " + p2 + " (O)";
                app.statusLabel.Text = "X played";

                app.CurrentPlayer = 2;

            else
                app.Board(row,col) = -1;

                switch cellNum
                    case 1, app.Button.Text   = "O"; app.Button.Enable   = "off";
                    case 2, app.Button_2.Text = "O"; app.Button_2.Enable = "off";
                    case 3, app.Button_3.Text = "O"; app.Button_3.Enable = "off";
                    case 4, app.Button_4.Text = "O"; app.Button_4.Enable = "off";
                    case 5, app.Button_5.Text = "O"; app.Button_5.Enable = "off";
                    case 6, app.Button_6.Text = "O"; app.Button_6.Enable = "off";
                    case 7, app.Button_7.Text = "O"; app.Button_7.Enable = "off";
                    case 8, app.Button_8.Text = "O"; app.Button_8.Enable = "off";
                    case 9, app.Button_9.Text = "O"; app.Button_9.Enable = "off";
                end

                p1 = getPlayerName(app,1);
                app.TurnLabel.Text = "Turn: " + p1 + " (X)";
                app.statusLabel.Text = "O played";

                app.CurrentPlayer = 1;
            end

            % Send accepted move to Simulink
            sendMoveToSimulink(app, movedPlayer, cellNum);

            % Check winner / draw after every move
            result = checkGameState(app);

            if result == 1
                app.GameOver = true;

                p1 = getPlayerName(app,1);
                app.statusLabel.Text = "Winner: " + p1;
                app.TurnLabel.Text = "Game Over";

                app.Lamp2_2.Color = [0 1 0];
                app.WINNERLamp.Color = [0.8 0.8 0.8];

            elseif result == -1
                app.GameOver = true;

                p2 = getPlayerName(app,2);
                app.statusLabel.Text = "Winner: " + p2;
                app.TurnLabel.Text = "Game Over";

                app.Lamp2_2.Color = [0.8 0.8 0.8];
                app.WINNERLamp.Color = [0 1 0];

            elseif result == 2
                app.GameOver = true;

                app.statusLabel.Text = "Draw";
                app.TurnLabel.Text = "Game Over";

                app.Lamp2_2.Color = [1 1 0];
                app.WINNERLamp.Color = [1 1 0];

            end

            if ~app.GameOver
                mode = app.ModeDropDown.Value;

                if strcmp(mode,'Human vs AI') && app.CurrentPlayer == 2
                    app.PendingAIMove = true;

                elseif strcmp(mode,'AI vs Human') && app.CurrentPlayer == 1
                    app.PendingAIMove = true;

                elseif strcmp(mode,'AI vs AI')
                    app.PendingAIMove = true;

                else
                    app.PendingAIMove = false;
                end
            end
        end

        %Check game state
        function result = checkGameState(app)
            b = app.Board;

            lines = [sum(b,1), sum(b,2)', trace(b), trace(flipud(b))];

            if any(lines == 3)
                result = 1;      % Player 1 wins (X)
            elseif any(lines == -3)
                result = -1;     % Player 2 wins (O)
            elseif all(b(:) ~= 0)
                result = 2;      % Draw
            else
                result = 0;      % Game continues
            end
        end

        function obs = getRLObservation(app, playerNum)
            b = reshape(app.Board.',9,1);

            if playerNum == 1
                obs = b;
            else
                obs = -b;
            end
        end

        function cellNum = chooseAIMove(app)

            legalMoves = getLegalMoves(app);

            if isempty(legalMoves)
                cellNum = [];
                return;
            end

            % Current AI mark
            if app.CurrentPlayer == 1
                myMark = 1;
                oppMark = -1;
            else
                myMark = -1;
                oppMark = 1;
            end

            % 1) Win immediately if possible
            cellNum = findWinningMoveForMark(app, myMark);
            if ~isempty(cellNum)
                return;
            end

            % 2) Block opponent immediately if needed
            cellNum = findWinningMoveForMark(app, oppMark);
            if ~isempty(cellNum)
                return;
            end

            % 3) Optional randomized opening
            if nnz(app.Board) == 0
                openings = intersect([1 3 5 7 9], legalMoves);
                cellNum = openings(randi(numel(openings)));
                return;
            end

            % 4) Try RL agent
            if ~isempty(app.RLAgent)
                obs = getRLObservation(app, app.CurrentPlayer);
                act = getAction(app.RLAgent, {obs});
                proposed = act{1};

                if ismember(proposed, legalMoves)
                    cellNum = proposed;
                    return;
                end
            end

            % 5) Smart fallback
            cellNum = bestLegalFallback(app, legalMoves);
        end

        function runAIMove(app)
            if app.GameOver
                return;
            end

            % AI move is only for one-human-one-AI modes
            if ~(strcmp(app.ModeDropDown.Value,'Human vs AI') || strcmp(app.ModeDropDown.Value,'AI vs Human'))
                return;
            end

            if app.CurrentPlayer ~= app.AIPlayer
                return;
            end

            cellNum = chooseAIMove(app);

            if isempty(cellNum)
                return;
            end

            playMove(app, cellNum);
        end

        function runAutoMode(app)
            if app.GameOver
                return;
            end

            if ~strcmp(app.ModeDropDown.Value,'AI vs AI')
                return;
            end

            cellNum = chooseAIMove(app);

            if isempty(cellNum)
                return;
            end

            pause(0.25);   % small delay so you can see moves
            drawnow;

            playMove(app, cellNum);
        end

        function name = getPlayerName(app, playerNum)

            mode = app.ModeDropDown.Value;

            if strcmp(mode,'Human vs AI')
                if playerNum == 1
                    txt = string(app.Player1EditField.Value);
                    if strlength(strtrim(txt)) == 0
                        name = "Player 1";
                    else
                        name = txt;
                    end
                else
                    name = "AI";
                end
                return;
            end

            if strcmp(mode,'AI vs Human')
                if playerNum == 1
                    name = "AI";
                else
                    txt = string(app.Player2EditField.Value);
                    if strlength(strtrim(txt)) == 0
                        name = "Player 2";
                    else
                        name = txt;
                    end
                end
                return;
            end

            if strcmp(mode,'AI vs AI')
                if playerNum == 1
                    txt = string(app.Player1EditField.Value);
                    if strlength(strtrim(txt)) == 0
                        name = "AI 1";
                    else
                        name = txt;
                    end
                else
                    txt = string(app.Player2EditField.Value);
                    if strlength(strtrim(txt)) == 0
                        name = "AI 2";
                    else
                        name = txt;
                    end
                end
                return;
            end

            % Human vs Human
            if playerNum == 1
                txt = string(app.Player1EditField.Value);
                if strlength(strtrim(txt)) == 0
                    name = "Player 1";
                else
                    name = txt;
                end
            else
                txt = string(app.Player2EditField.Value);
                if strlength(strtrim(txt)) == 0
                    name = "Player 2";
                else
                    name = txt;
                end
            end
        end

        function legalMoves = getLegalMoves(app)
            legalMoves = [];
            for k = 1:9
                row = ceil(k/3);
                col = mod(k-1,3) + 1;
                if app.Board(row,col) == 0
                    legalMoves(end+1) = k; %#ok<AGROW>
                end
            end
        end

        function cellNum = bestLegalFallback(app, legalMoves)

            % Current AI mark in app.Board:
            % Player 1 = +1 (X)
            % Player 2 = -1 (O)
            if app.CurrentPlayer == 1
                myMark = 1;
                oppMark = -1;
            else
                myMark = -1;
                oppMark = 1;
            end

            % 1) Win if possible
            cellNum = findWinningMoveForMark(app, myMark);
            if ~isempty(cellNum) && ismember(cellNum, legalMoves)
                return;
            end

            % 2) Block opponent if needed
            cellNum = findWinningMoveForMark(app, oppMark);
            if ~isempty(cellNum) && ismember(cellNum, legalMoves)
                return;
            end

            % 3) Center
            if ismember(5, legalMoves)
                cellNum = 5;
                return;
            end

            % 4) Corner
            corners = intersect([1 3 7 9], legalMoves);
            if ~isempty(corners)
                cellNum = corners(randi(numel(corners)));
                return;
            end

            % 5) Side
            sides = intersect([2 4 6 8], legalMoves);
            if ~isempty(sides)
                cellNum = sides(randi(numel(sides)));
                return;
            end

            % Last fallback
            cellNum = legalMoves(randi(numel(legalMoves)));
        end

        function cellNum = findWinningMoveForMark(app, mark)
            cellNum = [];

            legalMoves = getLegalMoves(app);

            for k = legalMoves
                row = ceil(k/3);
                col = mod(k-1,3) + 1;

                testBoard = app.Board;
                testBoard(row,col) = mark;

                lines = [sum(testBoard,1), sum(testBoard,2)', trace(testBoard), trace(flipud(testBoard))];

                if mark == 1 && any(lines == 3)
                    cellNum = k;
                    return;
                elseif mark == -1 && any(lines == -3)
                    cellNum = k;
                    return;
                end
            end
        end

    end

    % Callbacks that handle component events
    methods (Access = private)

        % Code that executes after component creation
        function startupFcn(app)
            if ~bdIsLoaded(char(app.ModelName)) || ...
                    ~strcmp(get_param(char(app.ModelName), 'SimulationStatus'), 'running')
                error('YouBotGame:StartSimulation', ...
                    'Start the supplied offline Tic_Tac_Toe simulation before opening YouBotGame.');
            end

            if isfile("ticTacToeAgent_hard.mat")
                S = load("ticTacToeAgent_hard.mat","agent");
                app.RLAgent = S.agent;
                app.RLAgent.UseExplorationPolicy = false;
                app.statusLabel.Text = "DQN agent loaded";
            else
                app.statusLabel.Text = "Using rule-based moves";
            end
            initSimulinkHandshake(app);
            app.LastSequenceActive = 0;

            app.MoveWatcherTimer = timer( ...
                'ExecutionMode','fixedSpacing', ...
                'Period',0.1, ...
                'TimerFcn',@(~,~) watchForRobotDone(app));

            start(app.MoveWatcherTimer);
            clearMoveCommand(app);

        end

        % Button pushed function: ResetButton
        function ResetButtonPushed(app, event)
            app.Board = zeros(3,3);
            app.CurrentPlayer = 1;
            app.GameOver = false;

            app.Button.Text   = "";
            app.Button_2.Text = "";
            app.Button_3.Text = "";
            app.Button_4.Text = "";
            app.Button_5.Text = "";
            app.Button_6.Text = "";
            app.Button_7.Text = "";
            app.Button_8.Text = "";
            app.Button_9.Text = "";

            app.Button.Enable   = "on";
            app.Button_2.Enable = "on";
            app.Button_3.Enable = "on";
            app.Button_4.Enable = "on";
            app.Button_5.Enable = "on";
            app.Button_6.Enable = "on";
            app.Button_7.Enable = "on";
            app.Button_8.Enable = "on";
            app.Button_9.Enable = "on";

            app.Lamp2_2.Color = [0.8 0.8 0.8];
            app.WINNERLamp.Color = [0.8 0.8 0.8];
            app.statusLabel.Text = "Ready";

            set_param(char(app.MovePlayerBlockPath), 'Value', '0');
            set_param(char(app.MoveCellBlockPath), 'Value', '0');
            set_param(char(app.ValidMoveBlockPath), 'Value', 'false');
            assignin('base', char(app.SequenceVarName), 0);

            app.LastSequenceActive = 0;
            app.PendingAIMove = false;

            p1 = getPlayerName(app,1);
            app.TurnLabel.Text = "Turn: " + p1 + " (X)";

            if strcmp(app.ModeDropDown.Value,'AI vs Human')
                app.AIPlayer = 1;
                app.CurrentPlayer = 1;
                runAIMove(app);
            elseif strcmp(app.ModeDropDown.Value,'Human vs AI')
                app.AIPlayer = 2;
                app.CurrentPlayer = 1;
            elseif strcmp(app.ModeDropDown.Value,'AI vs AI')
                app.CurrentPlayer = 1;
                runAutoMode(app);
            else
                app.CurrentPlayer = 1;
            end

        end

        % Button pushed function: Button
        function ButtonPushed(app, event)
                handleHumanMove(app,1);
        end

        % Button pushed function: Button_2
        function Button_2Pushed(app, event)
                handleHumanMove(app,2);
        end

        % Button pushed function: Button_3
        function Button_3Pushed(app, event)
                handleHumanMove(app,3);
        end

        % Button pushed function: Button_4
        function Button_4Pushed(app, event)
                handleHumanMove(app,4);
        end

        % Button pushed function: Button_5
        function Button_5Pushed(app, event)
                handleHumanMove(app,5);
        end

        % Button pushed function: Button_6
        function Button_6Pushed(app, event)
                handleHumanMove(app,6);
        end

        % Button pushed function: Button_7
        function Button_7Pushed(app, event)
                handleHumanMove(app,7);
        end

        % Button pushed function: Button_8
        function Button_8Pushed(app, event)
                handleHumanMove(app,8);
        end

        % Button pushed function: Button_9
        function Button_9Pushed(app, event)
                handleHumanMove(app,9);
        end
    end

    % Component initialization
    methods (Access = private)

        % Create UIFigure and components
        function createComponents(app)

            % Create UIFigure and hide until all components are created
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Position = [100 100 640 480];
            app.UIFigure.Name = 'KUKA youBot | Tic-tac-toe';

            % Create Player1EditFieldLabel
            app.Player1EditFieldLabel = uilabel(app.UIFigure);
            app.Player1EditFieldLabel.HorizontalAlignment = 'right';
            app.Player1EditFieldLabel.Position = [45 400 49 22];
            app.Player1EditFieldLabel.Text = 'Player 1';

            % Create Player1EditField
            app.Player1EditField = uieditfield(app.UIFigure, 'text');
            app.Player1EditField.Position = [109 400 100 22];

            % Create Player2EditFieldLabel
            app.Player2EditFieldLabel = uilabel(app.UIFigure);
            app.Player2EditFieldLabel.HorizontalAlignment = 'right';
            app.Player2EditFieldLabel.Position = [425 400 49 22];
            app.Player2EditFieldLabel.Text = 'Player 2';

            % Create Player2EditField
            app.Player2EditField = uieditfield(app.UIFigure, 'text');
            app.Player2EditField.Position = [489 400 100 22];

            % Create ModeDropDownLabel
            app.ModeDropDownLabel = uilabel(app.UIFigure);
            app.ModeDropDownLabel.HorizontalAlignment = 'right';
            app.ModeDropDownLabel.Position = [246 400 35 22];
            app.ModeDropDownLabel.Text = 'Mode';

            % Create ModeDropDown
            app.ModeDropDown = uidropdown(app.UIFigure);
            app.ModeDropDown.Items = {'Human vs AI', 'Human vs Human', 'AI vs AI', 'AI vs Human'};
            app.ModeDropDown.Position = [296 400 100 22];
            app.ModeDropDown.Value = 'Human vs AI';

            % Create WINNERLampLabel
            app.WINNERLampLabel = uilabel(app.UIFigure);
            app.WINNERLampLabel.HorizontalAlignment = 'right';
            app.WINNERLampLabel.Position = [265 24 54 22];
            app.WINNERLampLabel.Text = 'WINNER';

            % Create WINNERLamp
            app.WINNERLamp = uilamp(app.UIFigure);
            app.WINNERLamp.Position = [334 24 20 20];
            app.WINNERLamp.Color = [0.8 0.8 0.8];

            % Create Button
            app.Button = uibutton(app.UIFigure, 'push');
            app.Button.ButtonPushedFcn = createCallbackFcn(app, @ButtonPushed, true);
            app.Button.Position = [208 302 40 39];

            % Create ResetButton
            app.ResetButton = uibutton(app.UIFigure, 'push');
            app.ResetButton.ButtonPushedFcn = createCallbackFcn(app, @ResetButtonPushed, true);
            app.ResetButton.Position = [506 24 100 22];
            app.ResetButton.Text = 'Reset';

            % Create Button_2
            app.Button_2 = uibutton(app.UIFigure, 'push');
            app.Button_2.ButtonPushedFcn = createCallbackFcn(app, @Button_2Pushed, true);
            app.Button_2.Position = [257 302 40 39];

            % Create Button_3
            app.Button_3 = uibutton(app.UIFigure, 'push');
            app.Button_3.ButtonPushedFcn = createCallbackFcn(app, @Button_3Pushed, true);
            app.Button_3.Position = [309 302 40 39];

            % Create Button_4
            app.Button_4 = uibutton(app.UIFigure, 'push');
            app.Button_4.ButtonPushedFcn = createCallbackFcn(app, @Button_4Pushed, true);
            app.Button_4.Position = [208 252 40 39];

            % Create Button_5
            app.Button_5 = uibutton(app.UIFigure, 'push');
            app.Button_5.ButtonPushedFcn = createCallbackFcn(app, @Button_5Pushed, true);
            app.Button_5.Position = [257 252 40 39];

            % Create Button_6
            app.Button_6 = uibutton(app.UIFigure, 'push');
            app.Button_6.ButtonPushedFcn = createCallbackFcn(app, @Button_6Pushed, true);
            app.Button_6.Position = [309 252 40 39];

            % Create Button_7
            app.Button_7 = uibutton(app.UIFigure, 'push');
            app.Button_7.ButtonPushedFcn = createCallbackFcn(app, @Button_7Pushed, true);
            app.Button_7.Position = [208 200 40 39];

            % Create Button_8
            app.Button_8 = uibutton(app.UIFigure, 'push');
            app.Button_8.ButtonPushedFcn = createCallbackFcn(app, @Button_8Pushed, true);
            app.Button_8.Position = [257 200 40 39];

            % Create Button_9
            app.Button_9 = uibutton(app.UIFigure, 'push');
            app.Button_9.ButtonPushedFcn = createCallbackFcn(app, @Button_9Pushed, true);
            app.Button_9.Position = [309 200 40 39];

            % Create Lamp2_2
            app.Lamp2_2 = uilamp(app.UIFigure);
            app.Lamp2_2.Position = [238 25 20 20];
            app.Lamp2_2.Color = [0.8 0.8 0.8];

            % Create TurnLabel
            app.TurnLabel = uilabel(app.UIFigure);
            app.TurnLabel.Position = [275 110 88 30];
            app.TurnLabel.Text = 'Turn';

            % Create statusLabel
            app.statusLabel = uilabel(app.UIFigure);
            app.statusLabel.Position = [208 76 155 22];
            app.statusLabel.Text = 'status';

            % Show the figure after all components are created
            app.UIFigure.Visible = 'on';
        end
    end

    % App creation and deletion
    methods (Access = public)

        % Construct app
        function app = YouBotGame

            % Create UIFigure and components
            createComponents(app)

            % Register the app with App Designer
            registerApp(app, app.UIFigure)

            % Execute the startup function
            runStartupFcn(app, @startupFcn)

            if nargout == 0
                clear app
            end
        end

        % Code that executes before app deletion
        function delete(app)

            if ~isempty(app.MoveWatcherTimer) && isvalid(app.MoveWatcherTimer)
                stop(app.MoveWatcherTimer);
                delete(app.MoveWatcherTimer);
            end
            % Delete UIFigure when app is deleted
            if isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end
    end
end
