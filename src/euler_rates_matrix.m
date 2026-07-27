% EULER_RATES_MATRIX.M
% Compute the transformation matrix W that maps body angular rates
% to Euler angle rates: eta_dot = W(phi,theta) * omega_body
%
% INPUT:
%   phi   - roll angle (rad)
%   theta - pitch angle (rad)
%
% OUTPUT:
%   W - 3x3 Euler rate matrix
%
% NOTE: Singular at theta = +/- 90 deg. This project limits tilt to 30 deg.

function W = euler_rates_matrix(phi, theta)
    cphi = cos(phi);
    sphi = sin(phi);
    cth  = cos(theta);
    tth  = tan(theta);

    W = [1,  sphi*tth,  cphi*tth;
         0,  cphi,      -sphi;
         0,  sphi/cth,  cphi/cth];
end
