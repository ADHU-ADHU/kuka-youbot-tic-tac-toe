function checkYouBot
% Offline checks for the exported MATLAB functions. No Simulink or hardware.
% Distances are in millimetres. The board is numbered row by row.

    clear DecodeMove
    cleanup = onCleanup(@resetDecoder); %#ok<NASGU>
    cells = [300 60 -95; 300 0 -95; 300 -60 -95; ...
             240 60 -95; 240 0 -95; 240 -60 -95; ...
             180 60 -95; 180 0 -95; 180 -60 -95];
    stackX = [220 -130 -5];
    stackO = [220  130 -5];
    dz = [0 0 20];
    above = [0 0 50];
    params = {cells, stackX, stackO, dz(3), above(3)};

    % First pick from X, placing on the centre square.
    [place, highPlace, pick, accepted, highPick] = DecodeMove(5,true,1,params{:});
    assert(accepted && isequal(place,cells(5,:)) && isequal(pick,stackX));
    assert(isequal(highPlace,place+above) && isequal(highPick,pick+above));

    % Holding the signal high must neither select a new cell nor use a cube.
    [holdPlace,~,holdPick,accepted] = DecodeMove(4,true,1,params{:});
    assert(~accepted && isequal(holdPlace,place) && isequal(holdPick,pick));
    DecodeMove(5,false,1,params{:});

    % Invalid cell and player IDs must leave both stacks unchanged.
    for cmd = [0 1; 10 2; 2 3].'
        [~,~,~,accepted] = DecodeMove(cmd(1),true,cmd(2),params{:});
        assert(~accepted);
        DecodeMove(cmd(1),false,cmd(2),params{:});
    end
    [~,~,pickO,accepted] = DecodeMove(1,true,2,params{:});
    assert(accepted && isequal(pickO,stackO));
    DecodeMove(1,false,2,params{:});
    [~,~,nextX,accepted] = DecodeMove(2,true,1,params{:});
    assert(accepted && isequal(nextX,stackX-dz));

    % Both analytical branches should reconstruct each target in position.
    poses = [cells; stackX; stackO; nextX];
    poses = [poses; poses+above];
    worst = 0;
    for k = 1:size(poses,1)
        p = poses(k,:).';
        [~,~,up,down] = youBotIK(p(1),p(2),p(3),-1);
        residual = max(norm(up-p),norm(down-p));
        assert(isfinite(residual) && residual < 1e-6, 'IK mismatch at pose %d', k);
        worst = max(worst,residual);
    end
    fprintf('Decoder checks passed. %d poses, both branches, max error %.3g mm.\n', ...
            size(poses,1),worst);
end

function resetDecoder
    clear DecodeMove
end
