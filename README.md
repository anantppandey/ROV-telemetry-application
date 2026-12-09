# Underwater Vehicle Simulator

A native desktop application (Python, PySide6 / Qt Quick) that simulates a small underwater vehicle and lets an operator monitor and control it. There is no hardware, browser or web component: the physics runs in a Python `Controller` object and the dashboard is written in QML.

![Underwater Vehicle dashboard](application.png)

## AI Tools Disclosure

AI coding assistants were used on this project: **Claude** (Anthropic) and **ChatGPT** (OpenAI).

The assignment was broken into small steps, with AI help at each stage:

1. Set up Qt/QML
2. Add a rectangle that moves
3. Connect it to the Python movement code
4. Divide the layout into sections
5. Restrict the rectangle's movement to the main box (no separate logic was needed once the map was added)
6. Add borders and titles to each section
7. Add arm/disarm
8. Add roll, pitch and yaw, initially for telemetry only
9. Add depth and the depth graph
10. Add trigonometry (a rotation matrix) for more accurate movement
11. Add PD control for the hold modes
12. Add the OpenStreetMap view
13. Final integration and code cleanup
14. Checking against the requirements
15. Creation of this README

Finally I reviewed the resulting code and can explain and modify every part of it.

## Files

| File       | Purpose                                                                                |
| ---------- | -------------------------------------------------------------------------------------- |
| `main.py`  | Simulation and control logic (`Controller` class), exposed to QML as `controller`      |
| `main.qml` | Dashboard: telemetry, controls, depth-vs-time plot, OpenStreetMap view, keyboard input |

## Requirements and running

- Python 3.10 or newer
- PySide6 **6.8 or newer** (needed for `QtGraphs`; `QtLocation` and `QtPositioning` are used for the map)
- Internet access for the OpenStreetMap tiles (everything else works offline)
- Linux (developed on Ubuntu 24.04)

```bash
pip install PySide6
python3 main.py
```

`main.qml` must sit next to `main.py`.

## Controls

The window must have focus. Movement keys only work while the vehicle is **armed**.

| Key       | Action                        |
| --------- | ----------------------------- |
| `W` / `S` | Forward / backward            |
| `A` / `D` | Sideways left / right         |
| `R` / `F` | Rise / dive                   |
| `J` / `L` | Turn left / right (yaw)       |
| `U` / `O` | Roll -1° / +1° per key event  |
| `I` / `K` | Pitch +1° / -1° per key event |

On screen: **ARM / DISARM** button, **Manual / Depth Hold / Heading Hold** mode buttons, and **Target depth (m)** / **Target heading (°)** fields (type a value and press Enter or Set). The depth field is only active in Depth Hold and the heading field only in Heading Hold.

## What the dashboard shows

- Armed state, mode, roll, pitch, yaw, depth, and battery (voltage and percent)
- A live depth-versus-time plot (rolling 60 s window, sampled every 200 ms; the depth axis grows automatically past 10 m)
- An OpenStreetMap view with the vehicle marker (rotates with yaw), a track line, and a "Follow vehicle" toggle. Dragging the map turns following off.

## How it works

### Simulation (`main.py`)

A `QTimer` calls `updateMovement()` every 20 ms (50 Hz) on the Qt main thread. The step is small and cheap, and `dt` is measured from the real clock and capped at 50 ms, so the interface stays responsive.

1. **Commands** come from the held keys (or the hold controllers) as values in -1..1 per axis.
2. **Thruster response:** each thrust value follows its command with a first-order lag (time constant 0.15 s).
3. **Frame transform:** thrust is expressed in the vehicle frame (x forward, y right, z down) and rotated into the world frame using the roll/pitch/yaw rotation matrix (ZYX order).
4. **Drag:** `velocity += (thrust * acceleration - drag * velocity) * dt`. With acceleration 2 and drag 2 the top speed is 1 m/s.
5. **Position** is integrated from velocity. Depth is clamped at the surface (0 m).

Yaw has its own dynamics: yaw thrust (with the same 0.15 s lag) accelerates a yaw rate, and yaw drag limits it to a maximum of 60°/s. When the key is released the vehicle coasts to a stop.

World frame: forward = north, sideways = east, depth positive downward, yaw measured clockwise from north.

### Modes

- **Manual:** the keys command thrust directly.
- **Depth Hold:** a PD controller on depth error. `thrust_down = kp * (target - depth) - kd * vertical_velocity`, limited to ±1 (kp = 1.5, kd = 0.8). The model has no gravity or buoyancy, so no integral term is needed. R/F are ignored.
- **Heading Hold:** the turn rate is proportional to the shortest-angle heading error, `rate = clamp(2.0 * error, ±60°/s)`. This is a kinematic hold, so it bypasses the yaw thruster. J/L are ignored. Switching into a hold mode starts holding from the current depth or heading.

### Safety

- **Disarmed means zero thrust.** On disarm every thrust value is set to exactly 0 (not allowed to decay through the lag filter), and it stays at 0 while disarmed. Held keys are cleared. The vehicle can still coast from momentum under drag, but no thrust is applied.
- **1 s input timeout.** If no key press (including OS auto-repeat) arrives for 1 s, all held commands are cleared and thrust returns to zero.
- **Focus loss.** When the window loses focus, all keys are released.
- Key presses are ignored while disarmed.

### Battery

The battery starts at 100% and discharges at two fixed rates: **0.10 %/s when armed** and **0.02 %/s when disarmed**. Voltage is a linear map of the percentage from 13.0 V (0%) to 16.8 V (100%). Both are shown on the dashboard. The battery does not currently affect thrust.

### Interface (`main.qml`)

`main.qml` talks to Python through the `controller` context property. Python emits signals (`positionChanged`, `telemetryChanged`, `armChanged`, `modeChanged`, `targetsChanged`, `batteryChanged`) and QML calls Python slots (`toggleArm`, `setMode`, `setTargetDepth`, `setTargetHeading`, `setMovementKey`, `changeAngle`, `releaseAllKeys`). The map position is the start point (12.93117, 77.66990) plus the simulated north/east offsets in metres converted to degrees. The marker's `sourceItem` is a plain container with the triangle inside it, because `MapQuickItem` rotates its `sourceItem` about the top-left corner.

## Limitations

- Keyboard only; no joystick input.
- Roll and pitch are operator-set angles that change in 1° steps. They are not driven by thruster dynamics.
- No gravity, buoyancy, waves or water current.
