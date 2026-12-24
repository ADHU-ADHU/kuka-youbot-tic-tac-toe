function [placePose, abovePlacePose, pickPose, validMoveCmd, abovePickPose] = ...
    DecodeMove(cellIndex, validMoveCmdIn, MovePlayerID, cellPoseTable, ...
               stack1Pick, stack2Pick, pieceHeight, safeHeight)

    persistent prevCmd
    persistent lastPlacePose lastAbovePlacePose lastPickPose lastAbovePickPose
    persistent currStack1Pick currStack2Pick

    %pieceHeight = 0.01;   % piece thickness in z

    if isempty(prevCmd)
        prevCmd = false;

        lastPlacePose      = zeros(1,3);
        lastAbovePlacePose = zeros(1,3);
        lastPickPose       = zeros(1,3);
        lastAbovePickPose  = zeros(1,3);

        % Force persistent stack poses to row vectors [1x3]
        currStack1Pick = [stack1Pick(1), stack1Pick(2), stack1Pick(3)];
        currStack2Pick = [stack2Pick(1), stack2Pick(2), stack2Pick(3)];
    end

    % Default outputs = hold previous values
    placePose      = lastPlacePose;
    abovePlacePose = lastAbovePlacePose;
    pickPose       = lastPickPose;
    abovePickPose  = lastAbovePickPose;
    validMoveCmd   = false;

    % Rising-edge detect
    newCmd = logical(validMoveCmdIn) && ~prevCmd;
    prevCmd = logical(validMoveCmdIn);

    if ~newCmd
        return;
    end

    % Validate cell index
    if cellIndex < 1 || cellIndex > 9
        return;
    end

    % Place pose as row vector [1x3]
    newPlacePose = [cellPoseTable(cellIndex,1), ...
                    cellPoseTable(cellIndex,2), ...
                    cellPoseTable(cellIndex,3)];

    newAbovePlacePose = [newPlacePose(1), ...
                         newPlacePose(2), ...
                         newPlacePose(3) + safeHeight];

    % Pick pose based on player
    if MovePlayerID == 1
        newPickPose = [currStack1Pick(1), currStack1Pick(2), currStack1Pick(3)];
        newAbovePickPose = [currStack1Pick(1), currStack1Pick(2), currStack1Pick(3) + safeHeight];

        % Lower stack 1 for next pick
        currStack1Pick(3) = currStack1Pick(3) - pieceHeight;

    elseif MovePlayerID == 2
        newPickPose = [currStack2Pick(1), currStack2Pick(2), currStack2Pick(3)];
        newAbovePickPose = [currStack2Pick(1), currStack2Pick(2), currStack2Pick(3) + safeHeight];

        % Lower stack 2 for next pick
        currStack2Pick(3) = currStack2Pick(3) - pieceHeight;

    else
        return;
    end

    % Latch
    lastPlacePose      = newPlacePose;
    lastAbovePlacePose = newAbovePlacePose;
    lastPickPose       = newPickPose;
    lastAbovePickPose  = newAbovePickPose;

    % Outputs
    placePose      = lastPlacePose;
    abovePlacePose = lastAbovePlacePose;
    pickPose       = lastPickPose;
    abovePickPose  = lastAbovePickPose;
    validMoveCmd   = true;
end
