function [elbow_up, elbow_down, fk_up, fk_down] = youBotIK(X, Y, Z, grip)
% Inputs:
%   X, Y, Z  - target position (mm)
%   grip     - +1 = tool pointing UP, -1 = tool pointing DOWN
%
% Outputs:
%   elbow_up   - [q1,q2,q3,q4,q5] in degrees, elbow up solution
%   elbow_down - [q1,q2,q3,q4,q5] in degrees, elbow down solution
%   fk_up      - [X,Y,Z] FK verification of elbow_up solution (mm)
%   fk_down    - [X,Y,Z] FK verification of elbow_down solution (mm)

%% ── Robot Parameters ────────────────────────────────────────────────────
d1 = 147; a1 = 33; a2 = 155; a3 = 135; d5 = 218;

%% ── R_desired based on grip ─────────────────────────────────────────────
if grip >= 0
    % Tool pointing UP  (z-axis = [0,0,+1])
    R_desired = [-1,  0,  0;
                  0, -1,  0;
                  0,  0,  1];
else
    % Tool pointing DOWN (z-axis = [0,0,-1])
    R_desired = [-1,  0,  0;
                  0,  1,  0;
                  0,  0, -1];
end

%% ── Wrist Centre ────────────────────────────────────────────────────────
O  = [X; Y; Z];
z5 = R_desired(:,3);
Oc = O - d5 * z5;
Xc = Oc(1); Yc = Oc(2); Zc = Oc(3);

%% ── theta1 ──────────────────────────────────────────────────────────────
theta1r = atan2(Yc, Xc);

%% ── Arm plane geometry ──────────────────────────────────────────────────
r = sqrt(Xc^2 + Yc^2) - a1;
s = Zc - d1;

D = (r^2 + s^2 - a2^2 - a3^2) / (2 * a2 * a3);

% Clamp D to [-1,1] to avoid complex numbers at workspace boundary
D = max(-1, min(1, D));

q3_up   =  acos(D);
q3_down = -acos(D);

q2_up   = atan2(r,s) - atan2(a3*sin(q3_up),   a2 + a3*cos(q3_up));
q2_down = atan2(r,s) - atan2(a3*sin(q3_down), a2 + a3*cos(q3_down));

%% ── Wrist angles (inlined - no nested functions allowed in Simulink) ─────

% --- Elbow UP ---
c1  = cos(theta1r); s1  = sin(theta1r);
s23 = sin(q2_up + q3_up);
c23 = cos(q2_up + q3_up);
R03 = [c1*s23,  c1*c23, -s1;
       s1*s23,  s1*c23,  c1;
       c23,    -s23,      0];
R35     = R03' * R_desired;
t4_up   = atan2(R35(2,3), R35(1,3));
t5_up   = atan2(R35(3,1), R35(3,2));

% --- Elbow DOWN ---
s23 = sin(q2_down + q3_down);
c23 = cos(q2_down + q3_down);
R03 = [c1*s23,  c1*c23, -s1;
       s1*s23,  s1*c23,  c1;
       c23,    -s23,      0];
R35       = R03' * R_desired;
t4_down   = atan2(R35(2,3), R35(1,3));
t5_down   = atan2(R35(3,1), R35(3,2));

%% ── Output joint angles in degrees ─────────────────────────────────────
elbow_up   = rad2deg([theta1r, q2_up,   q3_up,   t4_up,   t5_up]);
elbow_down = rad2deg([theta1r, q2_down, q3_down, t4_down, t5_down]);

%% ── FK Verification (inlined) ───────────────────────────────────────────
% Helper: build one DH matrix (inlined as anonymous-style computation)
% H = DH(theta, d, a, alpha)

% --- FK for elbow UP ---
q1=theta1r; q2=q2_up; q3=q3_up; q4=t4_up; q5=t5_up;

th=q1;    d_=d1; a_=a1; al=-pi/2;
H1=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q2-pi/2; d_=0; a_=a2; al=0;
H2=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q3; d_=0; a_=a3; al=0;
H3=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q4+pi/2; d_=0; a_=0; al=pi/2;
H4=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q5; d_=d5; a_=0; al=0;
H5=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

T = H1*H2*H3*H4*H5;
fk_up = [T(1,4); T(2,4); T(3,4)];

% --- FK for elbow DOWN ---
q2=q2_down; q3=q3_down; q4=t4_down; q5=t5_down;

th=q1;    d_=d1; a_=a1; al=-pi/2;
H1=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q2-pi/2; d_=0; a_=a2; al=0;
H2=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q3; d_=0; a_=a3; al=0;
H3=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q4+pi/2; d_=0; a_=0; al=pi/2;
H4=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

th=q5; d_=d5; a_=0; al=0;
H5=[cos(th),-sin(th)*cos(al), sin(th)*sin(al), a_*cos(th);
    sin(th), cos(th)*cos(al),-cos(th)*sin(al), a_*sin(th);
    0,       sin(al),          cos(al),         d_;
    0,       0,                0,               1];

T = H1*H2*H3*H4*H5;
fk_down = [T(1,4); T(2,4); T(3,4)];
