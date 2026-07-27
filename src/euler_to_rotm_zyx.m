% EULER_TO_ROTM_ZYX.M
% Compute rotation matrix from ZYX Euler angles (intrinsic rotations).
% R = Rz(psi) * Ry(theta) * Rx(phi)
%
% INPUT:
%   phi   - roll angle (rad)
%   theta - pitch angle (rad)
%   psi   - yaw angle (rad)
%
% OUTPUT:
%   R - 3x3 rotation matrix mapping body-frame vectors to world-frame

function R = euler_to_rotm_zyx(phi, theta, psi)
    cphi = cos(phi); sphi = sin(phi);
    cth  = cos(theta); sth  = sin(theta);
    cpsi = cos(psi); spsi = sin(psi);

    R = [cth*cpsi,  sphi*sth*cpsi - cphi*spsi,  cphi*sth*cpsi + sphi*spsi;
         cth*spsi,  sphi*sth*spsi + cphi*cpsi,  cphi*sth*spsi - sphi*cpsi;
         -sth,      sphi*cth,                   cphi*cth];
end
