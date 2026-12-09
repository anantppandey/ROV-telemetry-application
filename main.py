import sys
import math
import time
from pathlib import Path

from PySide6.QtCore import QObject, Signal, Slot, QTimer
from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine


class Controller(QObject):

    positionChanged = Signal(float, float, float)
    armChanged = Signal(bool)
    telemetryChanged = Signal(int, int, int)
    modeChanged = Signal(str)
    targetsChanged = Signal(float, float)
    batteryChanged = Signal(float, float)   # percent, voltage

    def __init__(self):
        super().__init__()

        # Vehicle position
        self.forward = 0.0
        self.sideways = 0.0
        self.depth = 0.0

        # Vehicle velocity
        self.velocity_forward = 0.0
        self.velocity_sideways = 0.0
        self.velocity_down = 0.0

        # Thruster output (-1..1 per axis)
        self.thrust_forward = 0.0
        self.thrust_sideways = 0.0
        self.thrust_down = 0.0
        self.thrust_yaw = 0.0

        # Orientation (yaw_exact is the source of truth, yaw is the rounded value shown)
        self.roll = 0
        self.pitch = 0
        self.yaw = 0
        self.yaw_exact = 0.0
        self.yaw_rate = 0.0          # deg/s

        # Arm state
        self.armed = False

        # Operating mode: "manual", "depth_hold" or "heading_hold"
        self.mode = "manual"
        self.target_depth = 0.0
        self.target_heading = 0.0

        # Keys currently being held
        self.keys_down = set()

        # Safety: manual input timeout
        self.input_timeout = 1.0     # seconds
        self.last_input = time.monotonic()

        # Physics settings
        self.acceleration = 2.0
        self.drag = 2.0
        self.thruster_response = 0.15
        self.yaw_accel = 180.0       # deg/s^2 per unit thrust
        self.yaw_drag = 3.0          # terminal yaw rate = 180 / 3 = 60 deg/s

        # Hold controller settings
        self.depth_kp = 1.5          # thrust per metre of depth error
        self.depth_kd = 0.8          # damping on vertical speed
        self.heading_kp = 2.0        # turn rate (deg/s) per degree of error
        self.max_yaw_rate = 60.0     # deg/s limit while turning to a heading

        # Battery: percentage with two discharge rates (percent per second)
        self.battery_percent = 100.0
        self.discharge_armed = 0.10
        self.discharge_disarmed = 0.02
        self.v_full = 16.8           # voltage at 100 %
        self.v_empty = 13.0          # voltage at 0 %
        self._last_battery = None

        # Physics update timer
        self.last_update = time.monotonic()

        self.timer = QTimer(self)
        self.timer.timeout.connect(self.updateMovement)
        self.timer.start(20)

    # Arm / disarm
    @Slot()
    def toggleArm(self):
        self.armed = not self.armed

        if not self.armed:
            self.keys_down.clear()
            # Thrust must be exactly zero when disarmed (no lag decay)
            self.thrust_forward = 0.0
            self.thrust_sideways = 0.0
            self.thrust_down = 0.0
            self.thrust_yaw = 0.0

        self.armChanged.emit(self.armed)

    # Change operating mode
    @Slot(str)
    def setMode(self, mode):

        if mode not in ("manual", "depth_hold", "heading_hold"):
            return

        self.mode = mode

        # Start holding from the current depth / heading
        if mode == "depth_hold":
            self.target_depth = self.depth
        elif mode == "heading_hold":
            self.target_heading = float(self.yaw_exact % 360)

        self.modeChanged.emit(self.mode)
        self.targetsChanged.emit(self.target_depth, self.target_heading)

    # Set target depth (metres)
    @Slot(float)
    def setTargetDepth(self, depth):

        self.target_depth = max(0.0, depth)
        self.targetsChanged.emit(self.target_depth, self.target_heading)

    # Set target heading (degrees)
    @Slot(float)
    def setTargetHeading(self, heading):

        self.target_heading = heading % 360
        self.targetsChanged.emit(self.target_depth, self.target_heading)

    # Change orientation (yaw can also be turned continuously with Q / E)
    @Slot(str, int)
    def changeAngle(self, axis, step):

        if not self.armed:
            return

        if axis == "roll":
            self.roll = (self.roll + step) % 360

        elif axis == "pitch":
            self.pitch = (self.pitch + step) % 360

        elif axis == "yaw":
            # In Heading Hold the yaw is controlled automatically
            if self.mode == "heading_hold":
                return
            self.yaw_exact = (self.yaw_exact + step) % 360
            self.yaw = int(round(self.yaw_exact)) % 360

        else:
            return

        self.last_input = time.monotonic()
        self.telemetryChanged.emit(
            self.roll, self.pitch, self.yaw
        )

    # Register movement key press / release
    # QML must forward auto-repeat presses too, they refresh the 1 s timeout
    @Slot(str, bool)
    def setMovementKey(self, key, pressed):

        if pressed:
            if self.armed:
                self.keys_down.add(key)
                self.last_input = time.monotonic()
        else:
            self.keys_down.discard(key)

    # Release every key (call from QML when the window loses focus)
    @Slot()
    def releaseAllKeys(self):
        self.keys_down.clear()

    # Update vehicle movement continuously
    def updateMovement(self):

        now = time.monotonic()
        dt = min(now - self.last_update, 0.05)
        self.last_update = now

        # Safety: 1 s without operator input drops all held commands
        if self.keys_down and now - self.last_input > self.input_timeout:
            self.keys_down.clear()

        # Get movement commands from held keys
        forward = int("w" in self.keys_down) - int("s" in self.keys_down)
        sideways = int("d" in self.keys_down) - int("a" in self.keys_down)
        down = int("f" in self.keys_down) - int("r" in self.keys_down)  # R = rise
        turn = int("e" in self.keys_down) - int("q" in self.keys_down)

        # Depth Hold: PD control replaces the up/down keys
        if self.mode == "depth_hold":
            error = self.target_depth - self.depth
            down = self.depth_kp * error - self.depth_kd * self.velocity_down
            down = max(-1.0, min(1.0, down))

        # Thrusters: first-order lag when armed, hard zero when disarmed
        if self.armed:
            response = min(1.0, dt / self.thruster_response)
            self.thrust_forward += (forward - self.thrust_forward) * response
            self.thrust_sideways += (sideways - self.thrust_sideways) * response
            self.thrust_down += (down - self.thrust_down) * response
            self.thrust_yaw += (turn - self.thrust_yaw) * response
        else:
            self.thrust_forward = 0.0
            self.thrust_sideways = 0.0
            self.thrust_down = 0.0
            self.thrust_yaw = 0.0

        # Yaw: Heading Hold sets the turn rate from the error,
        # otherwise thrust accelerates the yaw rate against yaw drag
        if self.mode == "heading_hold" and self.armed:
            error = (self.target_heading - self.yaw_exact + 180) % 360 - 180
            self.yaw_rate = max(-self.max_yaw_rate,
                                min(self.max_yaw_rate, self.heading_kp * error))
        else:
            self.yaw_rate += (
                self.thrust_yaw * self.yaw_accel
                - self.yaw_drag * self.yaw_rate
            ) * dt

        self.yaw_exact = (self.yaw_exact + self.yaw_rate * dt) % 360

        new_yaw = int(round(self.yaw_exact)) % 360
        if new_yaw != self.yaw:
            self.yaw = new_yaw
            self.telemetryChanged.emit(self.roll, self.pitch, self.yaw)

        # Convert angles to radians (smooth yaw, not the rounded integer)
        roll = math.radians(self.roll)
        pitch = math.radians(self.pitch)
        yaw = math.radians(self.yaw_exact)

        cr, sr = math.cos(roll), math.sin(roll)
        cp, sp = math.cos(pitch), math.sin(pitch)
        cy, sy = math.cos(yaw), math.sin(yaw)

        # Transform local thrust into world directions
        world_forward = (
            cy * cp * self.thrust_forward
            + (cy * sp * sr - sy * cr) * self.thrust_sideways
            + (cy * sp * cr + sy * sr) * self.thrust_down
        )

        world_sideways = (
            sy * cp * self.thrust_forward
            + (sy * sp * sr + cy * cr) * self.thrust_sideways
            + (sy * sp * cr - cy * sr) * self.thrust_down
        )

        world_down = (
            -sp * self.thrust_forward
            + cp * sr * self.thrust_sideways
            + cp * cr * self.thrust_down
        )

        # Apply acceleration and drag to velocity
        self.velocity_forward += (
            world_forward * self.acceleration
            - self.drag * self.velocity_forward
        ) * dt

        self.velocity_sideways += (
            world_sideways * self.acceleration
            - self.drag * self.velocity_sideways
        ) * dt

        self.velocity_down += (
            world_down * self.acceleration
            - self.drag * self.velocity_down
        ) * dt

        # Update position using velocity
        self.forward += self.velocity_forward * dt
        self.sideways += self.velocity_sideways * dt
        self.depth += self.velocity_down * dt

        # Prevent vehicle from going above depth zero
        if self.depth < 0:
            self.depth = 0
            self.velocity_down = max(0, self.velocity_down)

        # Battery: drains faster when armed than when disarmed
        rate = self.discharge_armed if self.armed else self.discharge_disarmed
        self.battery_percent = max(0.0, self.battery_percent - rate * dt)

        percent = round(self.battery_percent, 1)
        if percent != self._last_battery:
            self._last_battery = percent
            voltage = self.v_empty + (self.v_full - self.v_empty) * percent / 100.0
            self.batteryChanged.emit(percent, round(voltage, 2))

        # Send updated position to QML
        self.positionChanged.emit(
            self.forward,
            self.sideways,
            self.depth
        )


# Start application
app = QGuiApplication(sys.argv)
engine = QQmlApplicationEngine()

controller = Controller()
engine.rootContext().setContextProperty("controller", controller)

engine.load(str(Path(__file__).parent / "main.qml"))

if not engine.rootObjects():
    sys.exit(-1)

sys.exit(app.exec())