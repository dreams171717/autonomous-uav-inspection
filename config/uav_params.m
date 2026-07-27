% UAV_PARAMS.M
% UAV physical parameters based on DJI Matrice 350 RTK class industrial drone.
%
% Reference platform: DJI Matrice 350 RTK
%   - Max takeoff mass: ~9.2 kg (with payload)
%   - Bare airframe mass: ~6.5 kg
%   - Max horizontal speed: 23 m/s (P-mode: 15 m/s)
%   - Max ascent acceleration: ~5 m/s^2
%   - Max flight time: ~55 min (no payload)
%   - IP rating: IP55 (weather resistant)
%   - Typical payload: LiDAR (e.g. Zenmuse L2) + RGB camera
%
% For this point-mass simulation we normalize by mass and work directly
% in acceleration space. The mass value is kept for documentation only.
%
% Near-shore adaptation notes (not simulated, documented for completeness):
%   - Anti-corrosion coating on airframe and motor housings
%   - Sealed battery compartment with desiccant pack
%   - Hydrophobic lens protection film for camera/LiDAR windows
%   - Salt-spray resistant fasteners (316 stainless steel)
%   - Conformal coating on ESCs and flight controller PCB

function p = uav_params()
    % Mass and inertia (documentation; mass cancels in point-mass model)
    p.mass           = 6.5;        % kg, bare airframe
    p.payload_mass   = 2.7;        % kg, LiDAR + RGB camera
    p.total_mass     = 9.2;        % kg, takeoff mass

    % Flight envelope
    p.max_speed      = 15.0;       % m/s, horizontal P-mode limit
    p.max_acc        = 4.0;        % m/s^2, acceleration limit per axis
    p.max_flight_time = 55 * 60;   % s, maximum endurance

    % Inspection payload (documentation)
    p.payload_desc   = 'LiDAR (Zenmuse L2 eqv.) + RGB camera';
end
