function [x, y] = lat_lon_to_cartesian(lat, lon, lat0, lon0)
%LAT_LON_TO_CARTESIAN Convert latitude/longitude to local Cartesian coordinates.
%
%   [x, y] = lat_lon_to_cartesian(lat, lon)
%       Uses the first point as the origin.
%
%   [x, y] = lat_lon_to_cartesian(lat, lon, lat0, lon0)
%       Uses (lat0, lon0) as the origin.
%
% Inputs:
%   lat  - Latitude in degrees
%   lon  - Longitude in degrees
%   lat0 - Origin latitude (degrees)
%   lon0 - Origin longitude (degrees)
%
% Outputs:
%   x - East coordinate (meters)
%   y - North coordinate (meters)

    % Earth radius (WGS84 mean radius)
    R = 6378137;

    if nargin < 3
        lat0 = lat(1);
        lon0 = lon(1);
    end

    % Convert to radians
    lat  = deg2rad(lat);
    lon  = deg2rad(lon);
    lat0 = deg2rad(lat0);
    lon0 = deg2rad(lon0);

    % Equirectangular approximation
    x = R * (lon - lon0) .* cos(lat0);
    y = R * (lat - lat0);
end