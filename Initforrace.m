%% gpx Data Check
% gpx data input
gpx1 = readgeotable('gpx/Darwin To Adelaide(2025).gpx');
lat1 = gpx1.Shape.Latitude;
lon1 = gpx1.Shape.Longitude;
ele1 = gpx1.Elevation;

% Route plot based on street map
% geoplot(lat1, lon1, 'b-', 'LineWidth', 2);
% geobasemap streets;
% title('Route: Darwin to Adelaide');

lat_all = lat1;
lon_all = lon1;
ele_all = ele1;
route_name = 'Route';


%% Process distance-elevation for each route
wgs84_ellipsoid = wgs84Ellipsoid('meters');

% Calculate cumulative distance
    distance_m = [0; cumsum(distance(lat_all(1:end-1), lon_all(1:end-1), ...
                                     lat_all(2:end),   lon_all(2:end), ...
                                     wgs84_ellipsoid))];

    % Create route table
    route_table = table(distance_m, lat_all, lon_all, ele_all, ...
                  'VariableNames', {'Distance_m', 'Latitude', 'Longitude', 'Elevation_m'});
    
    % Remove duplicates and get unique distances
    [dist_vec_unique, idx] = unique(route_table.Distance_m, 'stable');  
    lon_vec_unique = route_table.Longitude(idx);
    lat_vec_unique = route_table.Latitude(idx);
    ele_vec_unique = route_table.Elevation_m(idx);

    %% Create interpolation grid
    dist_grid = linspace(min(dist_vec_unique), max(dist_vec_unique), length(dist_vec_unique)*50);

    % Interpolate to regular grid
    lat_grid = interp1(dist_vec_unique, lat_vec_unique, dist_grid, 'linear');
    lon_grid = interp1(dist_vec_unique, lon_vec_unique, dist_grid, 'linear');
    ele_grid = interp1(dist_vec_unique, ele_vec_unique, dist_grid, 'linear');

    % Create griddedInterpolant objects
    F_lat_grid = griddedInterpolant(dist_grid, lat_grid, 'linear');
    F_lon_grid = griddedInterpolant(dist_grid, lon_grid, 'linear');  
    F_ele_grid = griddedInterpolant(dist_grid, ele_grid, 'linear');

    % Query new points every 3 meters
    dist_query = min(dist_grid):3:max(dist_grid);
    lat_interp = F_lat_grid(dist_query);
    lon_interp = F_lon_grid(dist_query);
    ele_interp = F_ele_grid(dist_query);

    % Create final distance vector with 3m spacing
    dist_i = dist_query(1):3:dist_query(end);
    
    % Smooth the data
    ele_i = smooth(dist_i, ele_interp, 21, 'moving');
    lat_i = smooth(dist_i, lat_interp, 5, 'moving');
    lon_i = smooth(dist_i, lon_interp, 5, 'moving');

    % Store processed data
    dist_vec = dist_i*1.00243;
    lat_vec = lat_i;
    lon_vec = lon_i;
    ele_vec = ele_i;
    
    % Output to workspace for Simulink 
    assignin('base', sprintf('dist_vec_%s', route_name), dist_vec);
    assignin('base', sprintf('lat_vec_%s', route_name), lat_vec);
    assignin('base', sprintf('lon_vec_%s', route_name), lon_vec);
    assignin('base', sprintf('ele_vec_%s', route_name), ele_vec);
    
    %% Calculate stop distance for Simulation
    dist_end = dist_i(end);
    err = 5;      % Error margin 0-5m
    stop_dis = dist_end - err;
    assignin('base', sprintf('stop_dis_%s', route_name), stop_dis);
    

% Control Stop（km）
stop_distances = [0, 322, 631, 988, 1212.3, 1496, 1694, 2181, 2434, 2720.5, 3027];
Total_km = 3027;


%% Plot Dis vs Ele
figure;
plot(dist_vec/1000, ele_vec, 'r','LineWidth',1.2);hold on;
for k = 1:numel(stop_distances)
    lbl = sprintf('Control Stop %.0f', k);
    xline(stop_distances(k), '--', lbl, ...
        'LabelHorizontalAlignment', 'center', ...
        'LabelVerticalAlignment', 'bottom', ...
        'HandleVisibility', 'off');
end
xlabel('Distance (km)'); ylabel('Elevation (m)');
title('Route Elevation Profile');
grid on;