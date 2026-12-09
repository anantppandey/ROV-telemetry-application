import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtGraphs
import QtLocation
import QtPositioning
Window {
    id: window
    visible: true
    visibility: Window.Maximized
    width: 1280
    height: 800
    title: "Underwater Vehicle"
    Rectangle {
        id: appBackground
        anchors.fill: parent
        color: "#14202B"
    }
    Item {
        id: inputArea
        anchors.fill: parent
        focus: true
        property bool armed: false
        property int roll: 0
        property int pitch: 0
        property int yaw: 0
        property real forward: 0
        property real sideways: 0
        property real depth: 0
        property real percent: 100
        property real voltage: 16.8
        property string mode: "manual"
        property real targetDepth: 0
        property real targetHeading: 0
        Connections {
            target: controller
            function onPositionChanged(forward, sideways, depth) {
                inputArea.forward = forward
                inputArea.sideways = sideways
                inputArea.depth = depth
            }
            function onArmChanged(armed) {
                inputArea.armed = armed
            }
            function onTelemetryChanged(roll, pitch, yaw) {
                inputArea.roll = roll
                inputArea.pitch = pitch
                inputArea.yaw = yaw
            }
            function onModeChanged(mode) {
                inputArea.mode = mode
            }
            function onTargetsChanged(depth, heading) {
                inputArea.targetDepth = depth
                inputArea.targetHeading = heading
                if (!depthField.activeFocus)
                    depthField.text = depth.toFixed(1)
                if (!headingField.activeFocus)
                    headingField.text = heading.toFixed(1)
            }
            function onBatteryChanged(percent, voltage) {
                inputArea.percent = percent
                inputArea.voltage = voltage
            }
        }
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_W)
                controller.setMovementKey("w", true)
            else if (event.key === Qt.Key_S)
                controller.setMovementKey("s", true)
            else if (event.key === Qt.Key_A)
                controller.setMovementKey("a", true)
            else if (event.key === Qt.Key_D)
                controller.setMovementKey("d", true)
            else if (event.key === Qt.Key_R)
                controller.setMovementKey("r", true)
            else if (event.key === Qt.Key_F)
                controller.setMovementKey("f", true)
            else if (event.key === Qt.Key_U)
                controller.changeAngle("roll", -1)
            else if (event.key === Qt.Key_O)
                controller.changeAngle("roll", 1)
            else if (event.key === Qt.Key_I)
                controller.changeAngle("pitch", 1)
            else if (event.key === Qt.Key_K)
                controller.changeAngle("pitch", -1)
            else if (event.key === Qt.Key_J)
                controller.setMovementKey("j", true)
            else if (event.key === Qt.Key_L)
                controller.setMovementKey("l", true)
            else
                return
            event.accepted = true
        }
        Keys.onReleased: function(event) {
            if (event.isAutoRepeat)
                return
            if (event.key === Qt.Key_W)
                controller.setMovementKey("w", false)
            else if (event.key === Qt.Key_S)
                controller.setMovementKey("s", false)
            else if (event.key === Qt.Key_A)
                controller.setMovementKey("a", false)
            else if (event.key === Qt.Key_D)
                controller.setMovementKey("d", false)
            else if (event.key === Qt.Key_R)
                controller.setMovementKey("r", false)
            else if (event.key === Qt.Key_F)
                controller.setMovementKey("f", false)
            else if (event.key === Qt.Key_J)
                controller.setMovementKey("j", false)
            else if (event.key === Qt.Key_L)
                controller.setMovementKey("l", false)
            else
                return
            event.accepted = true
        }
        Component.onCompleted: forceActiveFocus()
        Connections {
            target: window
            function onActiveChanged() {
                if (window.active) {
                    inputArea.forceActiveFocus()
                } else {
                    controller.releaseAllKeys()
                }
            }
            // If a target field was focused and then got disabled (mode change),
            // Qt leaves no key target. Give the keyboard back to the main item.
            function onActiveFocusItemChanged() {
                if (window.activeFocusItem !== depthField
                        && window.activeFocusItem !== headingField)
                    inputArea.forceActiveFocus()
            }
        }
        Row {
            anchors.fill: parent
            spacing: 0
            Rectangle {
                width: parent.width / 3
                height: parent.height
                color: "#1B2A38"
                Column {
                    anchors.fill: parent
                    spacing: 0
                    Rectangle {
                        width: parent.width
                        height: parent.height / 3
                        color: "#223446"
                        border.width: 1
                        border.color: "#34495B"
                        Text {
                            text: "Telemetry"
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.topMargin: 10
                            font.pixelSize: 18
                            font.weight: Font.Medium
                            color: "#F1F5F9"
                        }
                        Column {
                            anchors.fill: parent
                            anchors.topMargin: 42
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            anchors.bottomMargin: 8
                            spacing: 6

                            Rectangle {
                                width: parent.width
                                height: 48
                                radius: 7
                                color: inputArea.armed ? "#dcfce7" : "#fee2e2"
                                border.width: 1
                                border.color: inputArea.armed ? "#86efac" : "#fca5a5"

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 1

                                    Text {
                                        text: "STATUS"
                                        width: parent.parent.width - 12
                                        color: "#A9BAC9"
                                        font.pixelSize: Math.min(12, parent.width * 0.075)
                                        font.weight: Font.DemiBold
                                        horizontalAlignment: Text.AlignHCenter
                                    }

                                    Text {
                                        text: inputArea.armed ? "ARMED" : "DISARMED"
                                        width: parent.parent.width - 12
                                        color: inputArea.armed ? "#166534" : "#991b1b"
                                        font.pixelSize: Math.min(19, parent.width * 0.12)
                                        font.weight: Font.Bold
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            Grid {
                                width: parent.width
                                height: parent.height - 54
                                columns: 2
                                spacing: 6

                                Repeater {
                                    model: [
                                        { label: "ROLL", value: inputArea.roll + "°" },
                                        { label: "PITCH", value: inputArea.pitch + "°" },
                                        { label: "YAW", value: inputArea.yaw + "°" },
                                        { label: "DEPTH", value: inputArea.depth.toFixed(1) + " m" },
                                        { label: "MODE", value: inputArea.mode.replace("_", " ").toUpperCase() },
                                        { label: "BATTERY (" + inputArea.percent.toFixed(0) + " %)", value: inputArea.voltage.toFixed(1) + " V" }
                                    ]

                                    Rectangle {
                                        width: (parent.width - parent.spacing) / 2
                                        height: (parent.height - parent.spacing * 2) / 3
                                        radius: 7
                                        color: "#26394A"
                                        border.width: 1
                                        border.color: "#3B5368"

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 3

                                            Text {
                                                text: modelData.label
                                                width: parent.parent.width - 12
                                                color: "#A9BAC9"
                                                font.pixelSize: Math.max(9, Math.min(12, parent.width * 0.10))
                                                font.weight: Font.DemiBold
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                text: modelData.value
                                                width: parent.parent.width - 12
                                                color: "#F1F5F9"
                                                font.pixelSize: Math.max(11, Math.min(18, parent.width * 0.15))
                                                font.weight: Font.Bold
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Rectangle {
                        width: parent.width
                        height: parent.height / 3
                        color: "#1B2A38"
                        border.width: 1
                        border.color: "#34495B"
                        Text {
                            text: "Controls"
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.topMargin: 10
                            font.pixelSize: 18
                            font.weight: Font.Medium
                            color: "#F1F5F9"
                        }
                        Button {
                            id: armButton
                            width: 120
                            height: 40
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 50
                            text: inputArea.armed ? "DISARM" : "ARM"
                            focusPolicy: Qt.NoFocus
                            onClicked: controller.toggleArm()
                            background: Rectangle {
                                radius: 5
                                color: inputArea.armed
                                    ? "#dc2626"
                                    : "#16a34a"
                            }
                            contentItem: Text {
                                text: armButton.text
                                color: "white"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.pixelSize: 16
                                font.weight: Font.Medium
                            }
                        }
                        Row {
                            id: modeRow
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 104
                            spacing: 4
                            Repeater {
                                model: [
                                    { label: "Manual", value: "manual" },
                                    { label: "Depth Hold", value: "depth_hold" },
                                    { label: "Heading Hold", value: "heading_hold" }
                                ]
                                Button {
                                    id: modeButton
                                    width: (modeRow.parent.width - 20) / 3
                                    height: 34
                                    text: modelData.label
                                    focusPolicy: Qt.NoFocus
                                    onClicked: {
                                        controller.setMode(modelData.value)
                                        inputArea.forceActiveFocus()
                                    }
                                    background: Rectangle {
                                        radius: 4
                                        color: inputArea.mode === modelData.value
                                            ? "#1d4ed8"
                                            : "#6b7280"
                                    }
                                    contentItem: Text {
                                        text: modeButton.text
                                        color: "white"
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 146
                            spacing: 4
                            enabled: inputArea.mode === "depth_hold"
                            opacity: enabled ? 1.0 : 0.5
                            Text {
                                text: "Target depth (m)"
                                width: 122
                                height: 32
                                verticalAlignment: Text.AlignVCenter
                                color: "#E2E8F0"
                                font.pixelSize: 14
                            }
                            TextField {
                                id: depthField
                                width: 72
                                height: 32
                                font.pixelSize: 14
                                text: "0.0"
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 100
                                    decimals: 1
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onAccepted: {
                                    var v = parseFloat(text)
                                    if (!isNaN(v))
                                        controller.setTargetDepth(v)
                                    inputArea.forceActiveFocus()
                                }
                                Keys.onEscapePressed: inputArea.forceActiveFocus()
                            }
                            Button {
                                text: "Set"
                                width: 54
                                height: 32
                                focusPolicy: Qt.NoFocus
                                onClicked: {
                                    var v = parseFloat(depthField.text)
                                    if (!isNaN(v))
                                        controller.setTargetDepth(v)
                                    inputArea.forceActiveFocus()
                                }
                            }
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.top: parent.top
                            anchors.topMargin: 190
                            spacing: 4
                            enabled: inputArea.mode === "heading_hold"
                            opacity: enabled ? 1.0 : 0.5
                            Text {
                                text: "Target heading (°)"
                                width: 122
                                height: 32
                                verticalAlignment: Text.AlignVCenter
                                color: "#E2E8F0"
                                font.pixelSize: 14
                            }
                            TextField {
                                id: headingField
                                width: 72
                                height: 32
                                font.pixelSize: 14
                                text: "0.0"
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 360
                                    decimals: 1
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onAccepted: {
                                    var v = parseFloat(text)
                                    if (!isNaN(v))
                                        controller.setTargetHeading(v)
                                    inputArea.forceActiveFocus()
                                }
                                Keys.onEscapePressed: inputArea.forceActiveFocus()
                            }
                            Button {
                                text: "Set"
                                width: 54
                                height: 32
                                focusPolicy: Qt.NoFocus
                                onClicked: {
                                    var v = parseFloat(headingField.text)
                                    if (!isNaN(v))
                                        controller.setTargetHeading(v)
                                    inputArea.forceActiveFocus()
                                }
                            }
                        }
                        Text {
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 4
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            color: "#A9BAC9"
                            font.pixelSize: 10
                            text: "W/S forward/back   A/D left/right   R/F rise/dive\n"
                                + "J/L turn   U/O roll   I/K pitch   (keys work only when armed)"
                        }
                    }
                    Rectangle {
                        id: graphSection
                        width: parent.width
                        height: parent.height / 3
                        color: "#1B2A38"
                        border.width: 1
                        border.color: "#34495B"
                        property double startTime: Date.now()
                        Text {
                            text: "Graph"
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.topMargin: 5
                            font.pixelSize: 18
                            font.weight: Font.Medium
                            color: "#F1F5F9"
                        }
                        Text {
                            text: "Depth: " + inputArea.depth.toFixed(1) + " m"
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.leftMargin: 8
                            anchors.topMargin: 28
                            font.pixelSize: 12
                            color: "#CBD5E1"
                        }
                        Column {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 48
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 18
                            width: 28
                            z: 2
                            spacing: 0
                            Repeater {
                                model: 6
                                Text {
                                    width: 28
                                    height: (graphSection.height - 70) / 6
                                    text: (index * -depthAxis.min / 5).toFixed(0)
                                    color: "#A9BAC9"
                                    font.pixelSize: 10
                                    horizontalAlignment: Text.AlignRight
                                    verticalAlignment: index === 0 ? Text.AlignTop : Text.AlignVCenter
                                }
                            }
                        }
                        GraphsView {
                            id: depthGraph
                            anchors.fill: parent
                            anchors.topMargin: 43
                            anchors.leftMargin: 5
                            anchors.rightMargin: 5
                            anchors.bottomMargin: 5
                            axisX: ValueAxis {
                                id: timeAxis
                                min: 0
                                max: 60
                                tickInterval: 10
                                labelFormat: "%.0f"
                                titleText: "Time (s)"
                            }
                            axisY: ValueAxis {
                                id: depthAxis
                                min: -10
                                max: 0
                                tickInterval: 2
                                labelFormat: "%.0f"
                                labelsVisible: false
                                titleText: "Depth (m)"
                                color: "#A9BAC9"
                                titleColor: "#E2E8F0"
                                gridVisible: true
                                subGridVisible: false
                            }
                            LineSeries {
                                id: depthSeries
                                color: "#38BDF8"
                                width: 2
                            }
                        }
                        Timer {
                            interval: 200
                            running: true
                            repeat: true
                            onTriggered: {
                                var elapsed =
                                    (Date.now() - graphSection.startTime) / 1000
                                depthSeries.append(elapsed, -inputArea.depth)
                                var windowStart = Math.max(0, elapsed - 60)
                                while (
                                    depthSeries.count > 0 &&
                                    depthSeries.at(0).x < windowStart
                                ) {
                                    depthSeries.remove(0)
                                }
                                timeAxis.min = windowStart
                                timeAxis.max = windowStart + 60
                                var maxDepth = 0
                                for (var i = 0; i < depthSeries.count; i++) {
                                    maxDepth = Math.max(
                                        maxDepth,
                                        -depthSeries.at(i).y
                                    )
                                }
                                var range = Math.max(10, Math.ceil(maxDepth / 5) * 5)
                                depthAxis.min = -range
                                depthAxis.max = 0
                                depthAxis.tickInterval = range / 5
                            }
                        }
                    }
                }
            }
            Rectangle {
                id: movementArea
                width: parent.width * 2 / 3
                height: parent.height
                color: "#172633"
                border.width: 1
                border.color: "#34495B"
                Plugin {
                    id: osmPlugin
                    name: "osm"
                    PluginParameter {
                        name: "osm.useragent"
                        value: "UnderwaterVehicle/1.0 (desktop demo)"
                    }
                    PluginParameter {
                        name: "osm.mapping.providersrepository.disabled"
                        value: "true"
                    }
                    PluginParameter {
                        name: "osm.mapping.custom.host"
                        value: "https://tile.openstreetmap.org/"
                    }
                }
                Map {
                    id: map
                    anchors.fill: parent
                    anchors.margins: 1
                    plugin: osmPlugin
                    zoomLevel: 18
                    minimumZoomLevel: 3
                    maximumZoomLevel: 19
                    property real startLat: 12.93117
                    property real startLon: 77.66990
                    property var vehicleCoord: QtPositioning.coordinate(
                        startLat + inputArea.forward / 111320,
                        startLon + inputArea.sideways
                            / (111320 * Math.cos(startLat * Math.PI / 180))
                    )
                    onVehicleCoordChanged: {
                        if (follow.checked)
                            center = vehicleCoord
                        var n = track.pathLength()
                        if (n === 0
                            || track.coordinateAt(n - 1).distanceTo(vehicleCoord) > 1.5) {
                            track.addCoordinate(vehicleCoord)
                            if (n > 1500)
                                track.removeCoordinate(0)
                        }
                    }
                    Component.onCompleted: {
                        center = vehicleCoord
                        for (var i = 0; i < supportedMapTypes.length; i++) {
                            if (supportedMapTypes[i].name.toLowerCase().indexOf("custom") >= 0)
                                activeMapType = supportedMapTypes[i]
                        }
                    }
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        rotationScale: 1 / 120
                        property: "zoomLevel"
                    }
                    DragHandler {
                        target: null
                        onActiveChanged: {
                            if (active)
                                follow.checked = false
                        }
                        onTranslationChanged: function(delta) {
                            map.pan(-delta.x, -delta.y)
                        }
                    }
                    MapPolyline {
                        id: track
                        line.width: 3
                        line.color: "#ff9800"
                    }
                    MapQuickItem {
                        id: vehicleMarker
                        coordinate: map.vehicleCoord
                        anchorPoint.x: vehicle.width / 2
                        anchorPoint.y: vehicle.height / 2
                        // MapQuickItem forces its sourceItem to rotate around the top-left
                        // corner, so the sourceItem is a plain container and the rotation
                        // is applied to the Canvas inside it.
                        sourceItem: Item {
                          id: vehicle
                          width: 50
                          height: 50
                          Canvas {
                            anchors.fill: parent
                            rotation: inputArea.yaw
                            transformOrigin: Item.Center
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                ctx.beginPath()
                                var cx = width / 2
                                var cy = height / 2
                                ctx.moveTo(cx, cy - 23)        // tip
                                ctx.lineTo(cx + 13, cy + 11)   // base right
                                ctx.lineTo(cx - 13, cy + 11)   // base left
                                ctx.closePath()
                                ctx.fillStyle = "dodgerblue"
                                ctx.fill()
                                ctx.strokeStyle = "#17436b"
                                ctx.lineWidth = 2
                                ctx.stroke()
                            }
                          }
                        }
                    }
                }
                Rectangle {
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 8
                    radius: 5
                    color: "#ccffffff"
                    implicitWidth: follow.implicitWidth + 12
                    implicitHeight: follow.implicitHeight
                    CheckBox {
                        id: follow
                        anchors.centerIn: parent
                        text: "Follow vehicle"
                        checked: true
                        focusPolicy: Qt.NoFocus
                        contentItem: Text {
                            text: follow.text
                            font: follow.font
                            color: "#1e293b"
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: follow.indicator.width + follow.spacing
                        }
                    }
                }
                Text {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.margins: 4
                    text: "© OpenStreetMap contributors"
                    font.pixelSize: 10
                    padding: 3
                    Rectangle {
                        anchors.fill: parent
                        z: -1
                        color: "#d0ffffff"
                    }
                }
            }
        }
    }
}