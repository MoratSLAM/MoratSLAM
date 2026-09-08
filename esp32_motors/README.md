# Morato ESP32 Motors

This project controls the traction and steering of the Morato robot using an ESP32 and a wireless controller via the Bluepad32 library. The firmware manages the steering, brake, gear, and ESC (Electronic Speed Controller) servos, and indicates system status through LEDs and a buzzer.

It uses:

- ESP32
- brushless motor ESC
- steering servo
- brake servo
- gear servo
- RGB LEDs and buzzer
- Bluetooth controller / Bluepad32

## Structure

```text
esp32_motors/
├── src/
│   └── main.cpp
├── lib/
├── include/
├── test/
├── platformio.ini
├── README.md
└── .gitignore
```

## Firmware functionality

The ESP32 firmware is responsible for interpreting controller commands and converting those signals into robot movement. In operation, it:

- reads the controller's analog axis to adjust steering
- controls the motor via the ESC
- engages and releases the robot brake
- toggles the gear direction (forward/reverse)
- performs initial calibration of the servos and ESC
- synchronizes the visual and audible state using LEDs and the buzzer
- manages controller pairing using the module's physical button
- disconnects and stops the robot if the joystick is lost

These actions allow the Morato to be controlled safely and responsively by a gamepad or compatible controller supported by Bluepad32.

## Robot controls

The main logic in `src/main.cpp` implements the following commands:

- left analog stick: steering direction
- X button: acceleration
- O button: braking
- R1 button: toggles between forward and reverse gear
- left/right D-pad: fine steering adjustment
- D-pad up: increases speed
- D-pad down: returns to minimum speed
- physical pairing button: restarts Bluetooth pairing

## Visual and audio states

The system uses LEDs and a buzzer to indicate different states, such as:

- controller connection: green LED
- acceleration: blue LED
- braking: red LED
- pairing: yellow LED
- controller failure or disconnection: flashing and audible warning signals

## Main files

- `src/main.cpp`: servo initialization, Bluepad32 callbacks, control logic, and main loop
- `platformio.ini`: PlatformIO configuration and project libraries

## Configuration

Open the `esp32_motors` folder in VS Code with PlatformIO installed.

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

## Notes

- the firmware uses an interrupt for the physical pairing button
- the motor is initially calibrated to avoid startup errors
- steering control includes fine adjustment via offset
- if the controller is lost, the robot enters a safe state with the ESC stopped and the brake engaged

This is the actuation part of the MoratSLAM project, responsible for receiving user commands and converting them into robot movement.
