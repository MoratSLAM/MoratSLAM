import pandas as pd
import numpy as np
from math import radians, cos, degrees
import folium
from scipy.spatial.distance import directed_hausdorff

# ==========================================
# GLOBAL SETTINGS
# ==========================================
ANGLE_ROTATION_DEGREES = 32

# ==========================================
# LOAD DATA AND REMOVE OUTLIERS ONLY
# ==========================================
gps_df = pd.read_csv('gps.csv')
med_lat = gps_df['latitude'].median()
med_lon = gps_df['longitude'].median()
outlier_filter = (np.abs(gps_df['latitude'] - med_lat) < 0.5) & \
                 (np.abs(gps_df['longitude'] - med_lon) < 0.5)
gps_df = gps_df[outlier_filter].copy()
gps_df.reset_index(drop=True, inplace=True)

top_df = pd.read_csv('nodes.csv')
top_df.rename(columns={'id': 'node_id'}, inplace=True)

if 'node_count' in top_df.columns:
    max_count = top_df['node_count'].max()
    top_df = top_df[top_df['node_count'] == max_count].copy()
    
top_df.reset_index(drop=True, inplace=True)

# ==========================================
# CONVERT GPS TO LOCAL METERS AND ALIGN ORIGINS (0, 0)
# ==========================================
R = 6378137 
lat0_rad = radians(gps_df['latitude'].iloc[0])
lon0_rad = radians(gps_df['longitude'].iloc[0])

gps_x, gps_y = [], []
for index, row in gps_df.iterrows():
    lat_rad = radians(row['latitude'])
    lon_rad = radians(row['longitude'])
    x = R * cos(lat0_rad) * (lon_rad - lon0_rad)
    y = R * (lat_rad - lat0_rad)
    gps_x.append(x)
    gps_y.append(y)

gps_df['x'] = gps_x
gps_df['y'] = gps_y

gps_df['x'] -= gps_df['x'].iloc[0]
gps_df['y'] -= gps_df['y'].iloc[0]

top_df['x'] -= top_df['x'].iloc[0]
top_df['y'] -= top_df['y'].iloc[0]

# ==========================================
# ROTATE RATSLAM USING THE PROVIDED ANGLE
# ==========================================
rotation_angle = radians(ANGLE_ROTATION_DEGREES)
cos_theta = np.cos(rotation_angle)
sin_theta = np.sin(rotation_angle)

top_df['aligned_x'] = top_df['x'] * cos_theta - top_df['y'] * sin_theta
top_df['aligned_y'] = top_df['x'] * sin_theta + top_df['y'] * cos_theta

# ==========================================
# HAUSDORFF DISTANCE CALCULATION AND INDEX CAPTURE
# ==========================================
coords_gps = np.column_stack((gps_df['x'], gps_df['y']))
coords_ratslam = np.column_stack((top_df['aligned_x'], top_df['aligned_y']))

hausdorff_ab_val, idx_gps_in_ab, idx_ratslam_in_ab = directed_hausdorff(coords_gps, coords_ratslam)
hausdorff_ba_val, idx_ratslam_in_ba, idx_gps_in_ba = directed_hausdorff(coords_ratslam, coords_gps)

if hausdorff_ab_val >= hausdorff_ba_val:
    hausdorff_distance = hausdorff_ab_val
    idx_max_gps = idx_gps_in_ab
    idx_max_ratslam = idx_ratslam_in_ab
else:
    hausdorff_distance = hausdorff_ba_val
    idx_max_gps = idx_gps_in_ba
    idx_max_ratslam = idx_ratslam_in_ba

print(f"Hausdorff distance calculated: {hausdorff_distance:.2f} meters")

# ==========================================
# CONVERT THE ROTATED RATSLAM BACK TO LAT/LON
# ==========================================
top_lat, top_lon = [], []
for index, row in top_df.iterrows():
    lat_calc_rad = lat0_rad + (row['aligned_y'] / R)
    lon_calc_rad = lon0_rad + (row['aligned_x'] / (R * cos(lat0_rad)))
    top_lat.append(degrees(lat_calc_rad))
    top_lon.append(degrees(lon_calc_rad))

top_df['latitude'] = top_lat
top_df['longitude'] = top_lon

# ==========================================
# GENERATE THE MAP WITH FOLIUM AND ADJUST THE ZOOM (FIT BOUNDS)
# ==========================================
mapa = folium.Map(tiles=None) 

folium.TileLayer(
    tiles='http://mt0.google.com/vt/lyrs=s&hl=pt-BR&x={x}&y={y}&z={z}',
    attr='Google Satellite',
    name='Google Satellite',
    max_zoom=26,
).add_to(mapa)

coordinates_gps = list(zip(gps_df['latitude'], gps_df['longitude']))
coordinates_ratslam = list(zip(top_df['latitude'], top_df['longitude']))

fg_gps = folium.FeatureGroup(name='ground truth')
folium.PolyLine(locations=coordinates_gps, color='blue', weight=3, opacity=0.8).add_to(fg_gps)
fg_gps.add_to(mapa)

fg_ratslam = folium.FeatureGroup(name='experience map')
folium.PolyLine(locations=coordinates_ratslam, color='red', weight=3, opacity=0.9).add_to(fg_ratslam)
fg_ratslam.add_to(mapa)

# ==========================================
# PLOT HAUSDORFF DISTANCE ON THE MAP
# ==========================================
gps_max_point = coordinates_gps[idx_max_gps]
ratslam_max_point = coordinates_ratslam[idx_max_ratslam]

fg_hausdorff = folium.FeatureGroup(name='Hausdorff Max Distance')

folium.PolyLine(
    locations=[gps_max_point, ratslam_max_point],
    color='yellow', weight=4, opacity=1.0, dash_array='8',
    tooltip=f'Largest error: {hausdorff_distance:.2f}m'
).add_to(fg_hausdorff)

folium.CircleMarker(gps_max_point, radius=3, color='blue', fill=True, fill_opacity=1, popup='GPS point').add_to(fg_hausdorff)
folium.CircleMarker(ratslam_max_point, radius=3, color='red', fill=True, fill_opacity=1, popup='RatSLAM point').add_to(fg_hausdorff)
fg_hausdorff.add_to(mapa)

folium.LayerControl().add_to(mapa)

# COMPUTE BOUNDING BOX (extremes for automatic zoom)
min_lat = min(gps_df['latitude'].min(), top_df['latitude'].min())
max_lat = max(gps_df['latitude'].max(), top_df['latitude'].max())
min_lon = min(gps_df['longitude'].min(), top_df['longitude'].min())
max_lon = max(gps_df['longitude'].max(), top_df['longitude'].max())

# Tell the map to focus exactly on these coordinates
mapa.fit_bounds([[min_lat, min_lon], [max_lat, max_lon]])

# ==========================================
# 8. CUSTOM MAP LEGEND (Automatic Size)
# ==========================================
# Using 'width: max-content' and 'height: auto' to fit perfectly,
# and 'bottom: 30px' to place it slightly lower in the screen corner.
legend_html = '''
<div style="
    position: fixed; 
    bottom: 30px; left: 30px; width: max-content; height: auto; 
    border:2px solid grey; z-index:9999; font-size:14px;
    background-color:white; opacity: 0.9; padding: 10px; border-radius: 5px;">
    <b style="display: block; margin-bottom: 5px;">Legend</b>
    <div style="margin-bottom: 3px;"><i style="background:blue; width: 12px; height: 12px; display: inline-block; margin-right: 5px; vertical-align: middle;"></i> <span style="vertical-align: middle;">ground truth</span></div>
    <div style="margin-bottom: 3px;"><i style="background:red; width: 12px; height: 12px; display: inline-block; margin-right: 5px; vertical-align: middle;"></i> <span style="vertical-align: middle;">experience map</span></div>
    <div><i style="background:yellow; width: 12px; height: 12px; display: inline-block; margin-right: 5px; vertical-align: middle;"></i> <span style="vertical-align: middle;">Max Hausdorff</span></div>
</div>
'''
mapa.get_root().html.add_child(folium.Element(legend_html))

output_file = 'trajectory_map_comparison.html'
mapa.save(output_file)
print(f"Map successfully generated at: {output_file}")