%% ============================================================
%  FIND THE BEST ROTATION ANGLE - RATSLAM x GPS
%
%  The code:
%
%  1 - Loads GPS
%  2 - Loads nodes.csv
%  3 - Finds the MAXIMUM node_count value
%  4 - Uses ONLY the nodes with that node_count
%  5 - Uses only x and y from those nodes
%  6 - Searches for the best angle to rotate RatSLAM
%
%  IMPORTANT:
%
%  NO translation alignment is performed.
%  NO aligned map is generated.
%  The goal is ONLY to find the best angle.
%
% ============================================================

clear;
clc;
close all;


%% ============================================================
% 1. CONFIGURATION
% ============================================================

% Files
GPS_FILE   = 'gps.csv';
NODES_FILE = 'nodes_odom.csv';


%% ============================================================
% 2. LOAD THE CSV FILES
% ============================================================

gps   = readtable(GPS_FILE);
nodes = readtable(NODES_FILE);


%% ============================================================
% 3. CHECK WHETHER THE REQUIRED COLUMNS EXIST
% ============================================================

% GPS
if ~ismember('latitude', gps.Properties.VariableNames)
    error('The column "latitude" does not exist in gps.csv.');
end

if ~ismember('longitude', gps.Properties.VariableNames)
    error('The column "longitude" does not exist in gps.csv.');
end

if ~ismember('altitude', gps.Properties.VariableNames)
    error('The column "altitude" does not exist in gps.csv.');
end


% RatSLAM
if ~ismember('node_count', nodes.Properties.VariableNames)
    error('The column "node_count" does not exist in nodes.csv.');
end

if ~ismember('x', nodes.Properties.VariableNames)
    error('The column "x" does not exist in nodes.csv.');
end

if ~ismember('y', nodes.Properties.VariableNames)
    error('The column "y" does not exist in nodes.csv.');
end


%% ============================================================
% 4. EXTRACT GPS DATA
% ============================================================

latitude  = gps.latitude;
longitude = gps.longitude;
altitude  = gps.altitude;


%% ============================================================
% 5. REMOVE INVALID GPS READINGS
% ============================================================

valid_gps = ~isnan(latitude) & ...
            ~isnan(longitude) & ...
            ~isnan(altitude);

latitude  = latitude(valid_gps);
longitude = longitude(valid_gps);
altitude  = altitude(valid_gps);


% Check whether there is data
if isempty(latitude)
    error('There are no valid GPS data.');
end


%% ============================================================
% 6. CONVERT GPS TO LOCAL COORDINATES
%
% The first GPS position will be considered as (0,0).
% ============================================================

lat0 = latitude(1);
lon0 = longitude(1);

% Approximate Earth radius [m]
R = 6378137;

gps_x = deg2rad(longitude - lon0) .* ...
        R .* ...
        cos(deg2rad(lat0));

gps_y = deg2rad(latitude - lat0) .* R;


%% ============================================================
% 7. FIND THE LAST node_count
%
% The "last map" will be defined by the MAXIMUM value of
% node_count present in nodes.csv.
% ============================================================

node_count = nodes.node_count;

% Remove possible NaNs
valid_node_count = ~isnan(node_count);

if ~any(valid_node_count)
    error('There are no valid node_count values in nodes.csv.');
end

% Highest node_count found
last_node_count = max(node_count(valid_node_count));


%% ============================================================
% 8. SELECT ONLY THE LAST node_count
%
% ONLY the x and y of the rows whose
% node_count matches the highest value found will be used.
% ============================================================

selected_rows = nodes.node_count == last_node_count;


% Extract x and y
node_x = nodes.x(selected_rows);
node_y = nodes.y(selected_rows);


%% ============================================================
% 9. REMOVE NaNs FROM RATSLAM NODES
% ============================================================

valid_nodes = ~isnan(node_x) & ...
              ~isnan(node_y);

node_x = node_x(valid_nodes);
node_y = node_y(valid_nodes);


%% ============================================================
% 10. CHECK WHETHER NODES EXIST
% ============================================================

if isempty(node_x)
    error(['No valid nodes were found for ' ...
           'node_count = %g.'], last_node_count);
end


%% ============================================================
% 11. PREPARE THE DATA FOR ALIGNMENT
% ============================================================

GPS = [gps_x(:), gps_y(:)];

RAT = [node_x(:), node_y(:)];


%% ============================================================
% 12. CENTER BOTH MAPS
%
% Centering is used ONLY to find
% the best rotation.
%
% This offset is not applied to the final result.
% ============================================================

gps_center = mean(GPS, 1);
rat_center = mean(RAT, 1);

GPS_centered = GPS - gps_center;
RAT_centered = RAT - rat_center;


%% ============================================================
% 13. ERROR FUNCTION
%
% For each angle:
%
%   1. Rotates RatSLAM
%   2. For each RatSLAM node, finds the nearest GPS point
%   3. Computes the error
%
% The lowest error determines the best angle.
% ============================================================

objective = @(theta) alignmentError( ...
    theta, ...
    RAT_centered, ...
    GPS_centered);


%% ============================================================
% 14. INITIAL ANGLE SEARCH
%
% -180° to +180°
%
% 721 points:
% approximately 0.5° between each evaluation.
% ============================================================

theta_range = linspace(-pi, pi, 721);

errors = zeros(size(theta_range));


for i = 1:length(theta_range)

    errors(i) = objective(theta_range(i));

end


%% ============================================================
% 15. FIND THE BEST INITIAL ANGLE
% ============================================================

[min_error_initial, index] = min(errors);

theta_initial = theta_range(index);


%% ============================================================
% 16. REFINE THE ANGLE
% ============================================================

options = optimset('Display', 'off');

theta_opt = fminsearch( ...
    objective, ...
    theta_initial, ...
    options);


%% ============================================================
% 17. CALCULATE THE FINAL ERROR
% ============================================================

final_error = objective(theta_opt);


%% ============================================================
% 18. CONVERT THE ANGLE TO DEGREES
% ============================================================

theta_initial_deg = rad2deg(theta_initial);
theta_opt_deg     = rad2deg(theta_opt);


%% ============================================================
% 19. SHOW RESULTS
% ============================================================

fprintf('\n');
fprintf('====================================================\n');
fprintf('          BEST RATSLAM ROTATION ANGLE\n');
fprintf('====================================================\n');

fprintf('\n');

fprintf('Last node_count found        : %g\n', ...
    last_node_count);

fprintf('RatSLAM nodes used           : %d\n', ...
    length(node_x));

fprintf('GPS points used              : %d\n', ...
    length(gps_x));

fprintf('\n');

fprintf('Initial search angle         : %.6f degrees\n', ...
    theta_initial_deg);

fprintf('Best angle found             : %.6f degrees\n', ...
    theta_opt_deg);

fprintf('Initial search error         : %.6f\n', ...
    min_error_initial);

fprintf('Final error                  : %.6f m²\n', ...
    final_error);

fprintf('\n');

fprintf('====================================================\n');


%% ============================================================
% 20. ERROR FUNCTION
% ============================================================

function error_value = alignmentError(theta, RAT, GPS)

    % ---------------------------------------------------------
    % Rotation matrix
    % ---------------------------------------------------------

    R = [cos(theta), -sin(theta);
         sin(theta),  cos(theta)];


    % ---------------------------------------------------------
    % Rotate RatSLAM
    % ---------------------------------------------------------

    RAT_rotated = (R * RAT')';


    % ---------------------------------------------------------
    % Distance from each RatSLAM node to the nearest GPS point
    % ---------------------------------------------------------

    distances = zeros(size(RAT_rotated, 1), 1);


    for k = 1:size(RAT_rotated, 1)

        dx = GPS(:,1) - RAT_rotated(k,1);
        dy = GPS(:,2) - RAT_rotated(k,2);

        distance = sqrt(dx.^2 + dy.^2);

        distances(k) = min(distance);

    end


    % ---------------------------------------------------------
    % Mean squared error
    % ---------------------------------------------------------

    error_value = mean(distances.^2);

end