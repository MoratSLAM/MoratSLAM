# MoratSLAM - RatSLAM on the Morato Robot

This repository contains the software, firmware, and hardware design files developed for the undergraduate thesis on applying visual RatSLAM-based navigation to the Morato autonomous mobile robot. The full thesis text is available in the [IFF Institutional Repository](http://bd.centro.iff.edu.br/jspui/handle/123456789/5496) in brazilian portuguese.

The project investigates how a neuroscience-inspired cognitive mapping system can be used for visual navigation, continuous localization, and topological mapping in real-world environments. The robot combines a Raspberry Pi, an ESP32-based sensor and motor system, a camera, wheel encoders, an IMU, and the ROS 2 implementation of OpenRatSLAM2.

The `rosbag2` recording used in the project is available in the [project's Google Drive folder](https://drive.google.com/drive/folders/1puZK2ipzJ4KoNzebD7oiGe_FvBh1Gc1U?usp=sharing). It can be used to reproduce and analyze the experiments described in the thesis.

## Video Demonstration (Embedded Deploy)

Check out the algorithm operating in real-time in the physical world. The timelapse video below demonstrates the simultaneous execution of the 3 fundamental modules of OpenRatSLAM2 (Pose Cells, Local View Cells, and Experience Map) running **100% embedded** on the rover's Raspberry Pi 4:

[![OpenRatSLAM2 Demonstration](https://img.youtube.com/vi/_61osJYgjcs/0.jpg)](https://youtu.be/_61osJYgjcs?si=uvE14MjBVqX_grQb)

## Repository Structure

```text
.
├── electronics/                 PCB design files and documentation
├── mechanical/                  Mechanical part files and documentation
├── esp32_motors/                ESP32 motor firmware
├── esp32_sensors/               ESP32 sensor firmware (PlatformIO)
├── microros_ws/                 micro-ROS setup submodule
├── plot_tools/                  Dataset and experiment plotting tools
└── ros2_ws/
	└── src/
		├── morato/               Robot drivers, monitoring, and visualization
		├── ratslam/              OpenRatSLAM2 ROS 2 package
		└── topological_msgs/     Custom OpenratSLAM2 ROS 2 messages
```

The `mechanical/` directory contains the files for the robot parts and structural components, while `electronics/` contains the PCB design files and documentation.

The `esp32_sensors/` folder contains the firmware for the sensor board, including IMU, GPS, and encoder acquisition, and the `esp32_motors/` folder contains the controller and motor actuation firmware. `plot_tools/` stores the scripts used to export ROS data, align RatSLAM with GPS, and generate the analysis plots. Each of these folders has its own README with more specific instructions and usage details: [`esp32_sensors/README.md`](esp32_sensors/README.md), [`esp32_motors/README.md`](esp32_motors/README.md), and [`plot_tools/README.md`](plot_tools/README.md).

## License and Copyright

The original work in this repository is distributed under the GNU General Public License v3.0. The complete license text is available in [LICENSE](LICENSE).

The original OpenRatSLAM2 repository is available at https://github.com/OpenRatSLAM2/ratslam. The project also includes the upstream source code and the GNU General Public License v3.0 in the OpenRatSLAM2 project itself, available at https://github.com/OpenRatSLAM2/ratslam?tab=GPL-3.0-1-ov-file. The license and copyright notices of that package and of the RatSLAM algorithm must be preserved when the package is used or modified.

## Initialization

Clone the repository and initialize its Git submodule. The repository currently has one submodule: `microros_ws/src/micro_ros_setup`.

```bash
git clone https://github.com/MoratSLAM/MoratSLAM.git
cd MoratSLAM
git submodule update --init --recursive
```

Install the ROS 2 and system dependencies required by the packages. For the OpenRatSLAM2 dependencies, see [`ros2_ws/src/ratslam/README.md`](ros2_ws/src/ratslam/README.md). Then build and source the ROS 2 workspace:

```bash
cd ros2_ws
source /opt/ros/$ROS_DISTRO/setup.bash
rosdep install --from-paths src --ignore-src -r -y
colcon build --symlink-install
source install/setup.bash
```

## Building micro-ROS

The micro-ROS tools and agent are built from the `microros_ws` workspace. From the repository root, run:

```bash
# Source the ROS 2 installation
source /opt/ros/$ROS_DISTRO/setup.bash

# Enter the micro-ROS workspace
cd microros_ws

# Update dependencies using rosdep
sudo apt update && rosdep update
rosdep install --from-paths src --ignore-src -y

# Build the micro-ROS tools and source them
colcon build
source install/local_setup.bash

# Download micro-ROS-Agent packages
ros2 run micro_ros_setup create_agent_ws.sh

# Build the micro-ROS agent
ros2 run micro_ros_setup build_agent.sh
source install/local_setup.bash
```

More information about `micro_ros_setup` can be found in its [official repository](https://github.com/micro-ROS/micro_ros_setup.git).

## Running the micro-ROS Agent

After building the agent and connecting the microcontroller, run:

```bash
ros2 run micro_ros_agent micro_ros_agent serial --dev /dev/ttyUSB0
```

## Running the ROS 2 Nodes

Run the following commands from a sourced ROS 2 workspace. On the robot, use the ROS Domain ID configured for the robot. A visualization PC must use the same ROS Domain ID and be connected to the same network.

### OpenRatSLAM2

The `ratslam` package is normally started through one of its launchers. For the Morato robot, use:

```bash
ros2 launch ratslam morato.launch
```

### Morato

The complete robot-side Morato system can be started with:

```bash
ros2 launch morato system_launch.py
```

This starts the micro-ROS agent, the camera/image node, and the Raspberry Pi performance monitor. To record all ROS 2 topics to a rosbag at the same time:

```bash
ros2 launch morato system_launch.py rec_bag:=true
```

To select a different micro-ROS serial port:

```bash
ros2 launch morato system_launch.py serial_port:=/dev/ttyACM0
```

The individual Morato nodes can also be run directly when only one function is needed:

```bash
ros2 run morato get_images
ros2 run morato rasp_perf_monitor
```

## Related Documentation

- [Undergraduate Thesis — Full Text in brazilian portuguese](http://bd.centro.iff.edu.br/jspui/handle/123456789/5496)
- [OpenRatSLAM2 package README](ros2_ws/src/ratslam/README.md)
- [Repository license](LICENSE)
- [OpenRatSLAM2 package license](ros2_ws/src/ratslam/LICENSE)
