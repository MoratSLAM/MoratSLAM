#!/usr/bin/env python3

import argparse
import csv
import os
import sqlite3
from pathlib import Path

import rclpy
from geometry_msgs.msg import PoseStamped
from rclpy.serialization import deserialize_message
from rosbag2_py import ConverterOptions, SequentialReader, StorageOptions
from sensor_msgs.msg import NavSatFix
from std_msgs.msg import Float64MultiArray
from topological_msgs.msg import TopologicalAction, TopologicalMap, ViewTemplate


# This helper keeps the reader setup in one place so all exporters follow the same ROS bag access pattern.
def open_bag_reader(bag_path):
    storage_options = StorageOptions(uri=bag_path, storage_id='sqlite3')
    converter_options = ConverterOptions('', '')
    reader = SequentialReader()
    reader.open(storage_options, converter_options)
    return reader


# GPS export is useful for reconstructing the trajectory and comparing robot motion with the map.
def export_gps_data(bag_path, topic_name, output_file):
    Path(output_file).parent.mkdir(parents=True, exist_ok=True)
    reader = open_bag_reader(bag_path)

    with open(output_file, 'w', newline='') as csvfile:
        writer = csv.writer(csvfile)
        writer.writerow(['stamp_sec', 'stamp_nsec', 'latitude', 'longitude', 'altitude'])

        while reader.has_next():
            topic, data, timestamp = reader.read_next()
            if topic == topic_name:
                msg = deserialize_message(data, NavSatFix)
                writer.writerow([msg.header.stamp.sec, msg.header.stamp.nanosec, msg.latitude, msg.longitude, msg.altitude])


# ViewTemplate contains the current active view, the relative angle, and the number of visual features.
def export_view_template(bag_path, topic_name, output_file):
    Path(output_file).parent.mkdir(parents=True, exist_ok=True)
    reader = open_bag_reader(bag_path)

    with open(output_file, 'w', newline='') as csvfile:
        writer = csv.writer(csvfile)
        writer.writerow(['stamp_sec', 'stamp_nsec', 'current_id', 'relative_rad', 'feature_count'])

        while reader.has_next():
            topic, data, timestamp = reader.read_next()
            if topic == topic_name:
                msg = deserialize_message(data, ViewTemplate)
                stamp_sec = msg.header.stamp.sec
                stamp_nsec = msg.header.stamp.nanosec
                current_id = msg.current_id
                relative_rad = msg.relative_rad
                feature_count = len(msg.feature) if hasattr(msg, 'feature') else 0
                writer.writerow([stamp_sec, stamp_nsec, current_id, relative_rad, feature_count])


# TopologicalAction records the transitions between nodes and the relative heading used by the map logic.
def export_topological_action(bag_path, topic_name, output_file):
    Path(output_file).parent.mkdir(parents=True, exist_ok=True)
    reader = open_bag_reader(bag_path)

    with open(output_file, 'w', newline='') as csvfile:
        writer = csv.writer(csvfile)
        writer.writerow(['stamp_sec', 'stamp_nsec', 'action', 'src_id', 'dest_id', 'relative_rad'])

        while reader.has_next():
            topic, data, timestamp = reader.read_next()
            if topic == topic_name:
                msg = deserialize_message(data, TopologicalAction)
                stamp_sec = msg.header.stamp.sec
                stamp_nsec = msg.header.stamp.nanosec
                action = msg.action
                src_id = msg.src_id
                dest_id = msg.dest_id
                relative_rad = msg.relative_rad
                writer.writerow([stamp_sec, stamp_nsec, action, src_id, dest_id, relative_rad])


# RobotPose stores position and orientation, which are needed to reconstruct the route taken by the robot.
def export_robot_pose(bag_path, topic_name, output_file):
    Path(output_file).parent.mkdir(parents=True, exist_ok=True)
    reader = open_bag_reader(bag_path)

    with open(output_file, 'w', newline='') as csvfile:
        writer = csv.writer(csvfile)
        writer.writerow(['stamp_sec', 'stamp_nsec', 'pos_x', 'pos_y', 'pos_z', 'ori_x', 'ori_y', 'ori_z', 'ori_w'])

        while reader.has_next():
            topic, data, timestamp = reader.read_next()
            if topic == topic_name:
                msg = deserialize_message(data, PoseStamped)
                stamp_sec = msg.header.stamp.sec
                stamp_nsec = msg.header.stamp.nanosec
                pos_x = msg.pose.position.x
                pos_y = msg.pose.position.y
                pos_z = msg.pose.position.z
                ori_x = msg.pose.orientation.x
                ori_y = msg.pose.orientation.y
                ori_z = msg.pose.orientation.z
                ori_w = msg.pose.orientation.w
                writer.writerow([stamp_sec, stamp_nsec, pos_x, pos_y, pos_z, ori_x, ori_y, ori_z, ori_w])


# TopologicalMap is extracted using SQLite directly because it contains multiple nodes and edges in one message.
def export_topological_map(bag_file, topic_name, nodes_csv, links_csv):
    conn = sqlite3.connect(f"file:{bag_file}?mode=ro", uri=True)
    cursor = conn.cursor()

    try:
        with open(nodes_csv, 'w', newline='') as nodes_file:
            node_writer = csv.writer(nodes_file)
            node_writer.writerow(['node_count', 'edge_count', 'stamp_sec', 'stamp_nsec', 'id', 'x', 'y', 'z', 'orientation_x', 'orientation_y', 'orientation_z', 'orientation_w'])

            with open(links_csv, 'w', newline='') as links_file:
                link_writer = csv.writer(links_file)
                link_writer.writerow(['id', 'source_id', 'destination_id', 'duration_sec', 'duration_nanosec'])

                cursor.execute("SELECT m.timestamp, m.data FROM messages m JOIN topics t ON m.topic_id = t.id WHERE t.name = ? ORDER BY m.timestamp", (topic_name,))

                for _, data in cursor:
                    msg = deserialize_message(data, TopologicalMap)
                    stamp_sec = msg.header.stamp.sec
                    stamp_nsec = msg.header.stamp.nanosec
                    node_count = msg.node_count
                    edge_count = msg.edge_count

                    for node in msg.node:
                        node_writer.writerow([node_count, edge_count, stamp_sec, stamp_nsec, node.id, node.pose.position.x, node.pose.position.y, node.pose.position.z, node.pose.orientation.x, node.pose.orientation.y, node.pose.orientation.z, node.pose.orientation.w])

                    for edge in msg.edge:
                        link_writer.writerow([edge.id, edge.source_id, edge.destination_id, edge.duration.sec, edge.duration.nanosec])
    finally:
        conn.close()


# System stats contains CPU and RAM usage, temperature, and frequency from a Raspberry Pi.
def export_system_stats(bag_path, topic_name, output_file):
    Path(output_file).parent.mkdir(parents=True, exist_ok=True)
    reader = open_bag_reader(bag_path)

    with open(output_file, 'w', newline='') as csvfile:
        writer = csv.writer(csvfile)
        writer.writerow(['timestamp_sec', 'cpu_usage_pct', 'ram_usage_pct', 'ram_usage_mb', 'cpu_temp_c', 'cpu_freq_mhz'])

        while reader.has_next():
            topic, data, timestamp = reader.read_next()
            if topic == topic_name:
                msg = deserialize_message(data, Float64MultiArray)
                # Verifica se a mensagem possui dados suficientes para evitar IndexError
                if len(msg.data) >= 6:
                    writer.writerow([
                        msg.data[0], # Timestamp_sec
                        msg.data[1], # CPU_Usage_%
                        msg.data[2], # RAM_Usage_%
                        msg.data[3], # RAM_Usage_MB
                        msg.data[4], # CPU_Temp_C
                        msg.data[5]  # CPU_Freq_MHz
                    ])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description='Export ROS bag data to CSV files')
    parser.add_argument('bag_file', help='Input .db3 file')
    parser.add_argument('--topic_root', default='morato', help='Topic root name used by the ROS system')
    parser.add_argument('--gps_topic', default='/gps', help='GPS topic to export')
    parser.add_argument('--stats_topic', default='/pi4/system_stats', help='System statistics topic to export')
    parser.add_argument('--output_path', default='.', help='Directory where the CSV files will be saved')
    args = parser.parse_args()

    output_dir = Path(args.output_path)
    output_dir.mkdir(parents=True, exist_ok=True)

    gps_output = output_dir / 'gps.csv'
    view_template_topic = '/' + args.topic_root + '/view_template'
    view_template_output = output_dir / 'vt_id.csv'
    topological_action_topic = '/' + args.topic_root + '/PoseCell/TopologicalAction'
    topological_action_output = output_dir / 'em_id.csv'
    robot_pose_topic = '/' + args.topic_root + '/ExperienceMap/RobotPose'
    robot_pose_output = output_dir / 'pose.csv'
    topological_map_topic = '/' + args.topic_root + '/ExperienceMap/Map'
    nodes_output = output_dir / 'nodes.csv'
    links_output = output_dir / 'links.csv'
    
    # Novos paths e tópicos
    sys_stats_output = output_dir / 'sys_stats.csv'
    sys_stats_topic = args.stats_topic

    rclpy.init()
    try:
        export_gps_data(args.bag_file, args.gps_topic, str(gps_output))
        export_view_template(args.bag_file, view_template_topic, str(view_template_output))
        export_topological_action(args.bag_file, topological_action_topic, str(topological_action_output))
        export_robot_pose(args.bag_file, robot_pose_topic, str(robot_pose_output))
        export_topological_map(args.bag_file, topological_map_topic, str(nodes_output), str(links_output))
        
        # Chamada da nova função
        export_system_stats(args.bag_file, sys_stats_topic, str(sys_stats_output))
    finally:
        rclpy.shutdown()