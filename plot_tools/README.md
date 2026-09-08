# Plot Tools for RatSLAM / GPS Analysis

This folder contains the scripts used to export ROS bag data, align the RatSLAM map with GPS, and generate plots and HTML visualizations for analysis.

The typical workflow is:

1. Export relevant ROS topics to CSV files.
2. Find the best rotation angle between the RatSLAM map and the GPS trajectory.
3. Use that angle in the HTML map generator.
4. Plot system statistics, experience maps, and ID histories.

---

## 1) File overview

### `extract_topics_to_csv.py`

Purpose:

- Reads a ROS2 bag file and exports selected topics to CSV files.
- Used to create the datasets consumed by the MATLAB and Python tools.

What it exports:

- `gps.csv`: GPS positions (`latitude`, `longitude`, `altitude`)
- `vt_id.csv`: visual template IDs and timestamps
- `em_id.csv`: experience map transitions
- `pose.csv`: robot pose information
- `nodes.csv`: RatSLAM node positions and metadata
- `links.csv`: RatSLAM links/edges
- `sys_stats.csv`: CPU/RAM/temperature/frequency data

How to run:

```bash
python extract_topics_to_csv.py /path/to/your_bag.db3 --topic_root morato --output_path /path/to/output_dir
```

Notes:

- The script expects a ROS2 bag in `.db3` format.
- `--topic_root` is used to build the RatSLAM topics expected by the project.
- The default values are usually appropriate for the Morato/RatSLAM stack.

---

### `rotation_angle_search.m`

Purpose:

- Finds the best rotation angle to align the RatSLAM map with the GPS trajectory.
- The algorithm compares the RatSLAM nodes with GPS data and searches for the angle that minimizes the alignment error.

Important idea:

- This script does not generate a final map.
- It only estimates the rotation needed for alignment.
- That angle is then reused by the HTML map script.

Inputs:

- `gps.csv`
- `nodes.csv` or the appropriate node file used by your dataset (the script currently points to `nodes_odom.csv` by default, so verify the file name before running)

How to run:

- Open MATLAB in this folder.
- Run the script:

```matlab
rotation_angle_search
```

What it prints:

- the best angle found
- the initial search error
- the refined error
- the number of GPS points and RatSLAM nodes used

Important:

- The value returned by this script must be copied into `gps_ratslam_html.py` as `ANGLE_ROTATION_DEGREES`.
- This is the rotation used to align RatSLAM coordinates before generating the final map.

---

### `gps_ratslam_html.py`

Purpose:

- Reads the GPS and RatSLAM node data.
- Applies the rotation calculated by `rotation_angle_search.m`.
- Converts the data to local coordinates and generates a Folium HTML map.
- Draws the ground truth trajectory, the RatSLAM experience map, and the maximum Hausdorff distance between both trajectories.

Key behavior:

- It loads `gps.csv` and `nodes.csv`.
- It removes GPS outliers.
- It aligns both trajectories by setting the first coordinate as the origin.
- It rotates the RatSLAM data using the angle found previously.
- It computes the Hausdorff distance between the two paths.
- It saves a file such as `trajectory_map_comparison.html`.

Important note about the rotation:

- This script does not estimate the angle by itself.
- It must use the angle obtained from `rotation_angle_search.m`.
- The script has a constant:

```python
ANGLE_ROTATION_DEGREES = 32
```

This value should be changed to the result reported by MATLAB, for example:

```python
ANGLE_ROTATION_DEGREES = 33.7
```

How to run:

```bash
python gps_ratslam_html.py
```

Expected result:

- A local HTML map is generated in the same folder.
- The output can be opened in a browser to compare the GPS trajectory against the RatSLAM map.

---

### `lat_lon_to_cartesian.m`

Purpose:

- Converts latitude/longitude coordinates into local Cartesian coordinates in meters.
- It is used by the MATLAB scripts to convert GPS data into a planar coordinate system for plotting.

Usage:

- Called internally by the plotting scripts.
- The default behavior uses the first GPS point as the origin.

Example:

```matlab
[x, y] = lat_lon_to_cartesian(lat, lon);
```

or

```matlab
[x, y] = lat_lon_to_cartesian(lat, lon, lat0, lon0);
```

---

### `plot_data_sys.m`

Purpose:

- Reads `sys_stats.csv` and plots system metrics over time.
- Used to visualize CPU usage, RAM usage, temperature, and clock frequency.

Plots included:

- CPU usage (%)
- RAM usage (%)
- RAM usage (MB)
- CPU temperature (°C)
- CPU frequency (MHz)

How to run:

- Open MATLAB in this folder.
- Ensure `sys_stats.csv` is present.
- Run:

```matlab
plot_data_sys
```

---

### `show_em.m`

Purpose:

- Visualizes the experience map and compares it with the GPS ground truth.
- Shows how the map evolves across time and computes trajectory error.

What it does:

- Loads `nodes.csv` and `gps.csv`
- Builds the experience map
- Aligns / offsets the data for visualization
- Generates figures for the final experience map
- Computes Euclidean error between the map trajectory and GPS
- Saves output figures in `Figures/Exp_Map`

How to run:

```matlab
show_em
```

Outputs:

- final experience map figures
- error plots
- generated files in the `Figures/Exp_Map` directory

---

### `show_id.m`

Purpose:

- Plots the historical values of visual template IDs and experience map IDs over time.
- Useful to inspect transitions between states and compare template activation with map transitions.

Inputs:

- `vt_id.csv`
- `em_id.csv`

How to run:

- Open MATLAB in this folder.
- Make sure the CSV files are present.
- Run:

```matlab
show_id
```

Output:

- A plot comparing template ID and experience ID over time
- PNG and EPS files in the `Figures` directory

---

## 2) Recommended execution order

To generate the full analysis pipeline, use this order:

1. Export ROS data:

```bash
python extract_topics_to_csv.py your_bag.db3 --topic_root morato --output_path .
```

2. Run angle search in MATLAB:

```matlab
rotation_angle_search
```

3. Copy the angle into `gps_ratslam_html.py` and update:

```python
ANGLE_ROTATION_DEGREES = <best_angle>
```

4. Generate the HTML map:

```bash
python gps_ratslam_html.py
```

5. Run the remaining MATLAB analysis scripts:

```matlab
show_em
show_id
plot_data_sys
```

---

## 3) Typical folder layout

After exporting the data and running the scripts, you will generally have:

- `gps.csv`
- `nodes.csv`
- `links.csv`
- `vt_id.csv`
- `em_id.csv`
- `sys_stats.csv`
- `trajectory_map_comparison.html`
- `Figures/Exp_Map/...`
- `Figures/vt_ex_ids.png`

---

## 4) Summary

These scripts together allow you to:

- export the ROS data,
- align RatSLAM with GPS,
- visualize the experience map,
- quantify trajectory error,
- inspect system metrics,
- and compare IDs over time.
