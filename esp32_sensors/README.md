# Morato ESP32 Sensors

This project collects data from the Morato robot's sensors and publishes it to ROS 2 via micro-ROS.

It uses:

- ESP32
- MPU6050 IMU
- wheel encoder
- serial GPS
- LEDs and buzzer for status

## Structure

```text
esp32_sensors/
├── src/
│   ├── main.cpp
│   ├── sensors_manager.cpp
│   └── sensors_manager.h
├── lib/
├── include/
├── test/
├── platformio.ini
├── README.md
└── .gitignore
```

## Firmware functionality

The ESP32 firmware is responsible for turning sensor signals into useful information for the ROS 2 system. In operation, it:

- reads wheel speed through the encoder
- updates the IMU and calculates the robot orientation in 3D space
- reads GPS data to obtain latitude and longitude
- combines the measurements into a single sensing dataset
- publishes the robot odometry on the `morato/odom` topic
- publishes the geographic position on the `morato/gps` topic
- keeps the system synchronized with the ROS agent via micro-ROS
- indicates the module status through LEDs and a buzzer

This information is used by other project modules for navigation, localization, and integration with SLAM algorithms.

## Published data

### Odometry

The `morato/odom` topic publishes:

- position
- orientation in quaternion
- linear velocity
- angular velocity

### GPS

The `morato/gps` topic publishes:

- latitude
- longitude
- number of satellites

Important note: in the current code, the altitude field of `NavSatFix` is being filled with the number of visible satellites instead of the actual GPS altitude value.

## Main files

- `src/main.cpp`: ROS initialization, publisher creation, and main loop
- `src/sensors_manager.h`: definition of the `SensorManager` class
- `src/sensors_manager.cpp`: sensor reading and consolidation
- `platformio.ini`: PlatformIO configuration

## Configuration

Open the `esp32_sensors` folder in VS Code with PlatformIO installed.

Build:

```bash
pio run
```

Upload to the ESP32:

```bash
pio run -t upload
```

Serial monitor:

```bash
pio device monitor
```

## Running with ROS 2

micro-ROS must be running before the firmware:

```bash
ros2 run micro_ros_agent micro_ros_agent serial --dev /dev/ttyUSB0
```

After that, the ESP32 publishes the topics to ROS 2.

## Notes

- the LEDs and buzzer indicate the module status
- the code synchronizes the session with ROS at startup
- data publication happens at regular intervals via timer

This is the sensor part of the MoratSLAM project, responsible for providing the information that feeds navigation and SLAM.
