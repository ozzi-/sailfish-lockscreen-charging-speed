/****************************************************************************
**
** Copyright (C) 2013 Jolla Ltd.
** Contact: Vesa Halttunen <vesa.halttunen@jollamobile.com>
**
****************************************************************************/

import QtQuick 2.6
import Sailfish.Silica 1.0
import org.nemomobile.systemsettings 1.0
import Nemo.Mce 1.0
import Nemo.Configuration 1.0

SilicaItem {
    id: batteryStatusIndicator

    property alias icon: batteryStatusIndicatorImage.source
    property alias text: batteryStatusIndicatorText.text
    property alias color: batteryStatusIndicatorText.color
    property bool usbPreparingMode
    readonly property bool isCharging: batteryStatus.chargerStatus == BatteryStatus.Connected

    height: Theme.iconSizeExtraSmall
    width: batteryStatusIndicatorText.x + batteryStatusIndicatorText.width
           + (speedIcon.visible ? speedIcon.width + Theme.paddingSmall : 0)
    visible: deviceInfo.hasFeature(DeviceInfo.FeatureBattery)

    BatteryStatus {
        id: batteryStatus
    }

    McePowerSaveMode {
        id: mcePowerSaveMode
    }

    DeviceInfo {
        id: deviceInfo
    }

    ConfigurationGroup {
        id: chargingConfig
        path: "/apps/patchmanager/charging-speed"
        property bool enabled: true
        property int displayMode: 0      // 0 = exact Watts, 1 = turtle/hare icons, 2 = text labels
        property int slowWatts: 6        // values <= slowWatts are "Slow"
        property int fastWatts: 10       // values >= fastWatts are "Fast"; the UI keeps slowWatts < fastWatts
        property string iconPath: "/usr/share/patchmanager/patches/sailfish-lockscreen-charging-speed/"
        property int interval: 4000
        property string currentPath: "/sys/class/power_supply/battery/current_now"
        property string voltagePath: "/sys/class/power_supply/battery/voltage_now"
        property string debugLog: ""      // on-screen debug log (shown in the settings page)
    }

    // ---- debug logging (bionic/debug-icons) ----
    // Mirrors console.log but also accumulates into chargingConfig.debugLog so the
    // Patchmanager settings page can show it on screen (no journal access needed).
    QtObject {
        id: debug
        function logDebug() {
            var parts = []
            for (var i = 0; i < arguments.length; i++) parts.push(String(arguments[i]))
            var line = parts.join(" ")
            console.log(line)
            var d = new Date()
            var ts = ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2) + ":" + ("0" + d.getSeconds()).slice(-2)
            chargingConfig.debugLog = (chargingConfig.debugLog + "\n" + ts + " " + line).slice(-4000)
        }
    }

    Component.onCompleted: debug.logDebug("[charging-speed] component loaded | batteryFeature=", deviceInfo.hasFeature(DeviceInfo.FeatureBattery), "| visible=", batteryStatusIndicator.visible, "| w/h=", batteryStatusIndicator.width, batteryStatusIndicator.height, "| chargerStatus=", batteryStatus.chargerStatus, "| chargePct=", batteryStatus.chargePercentage, "| isCharging=", batteryStatusIndicator.isCharging, "| enabled=", chargingConfig.enabled, "| displayMode=", chargingConfig.displayMode, "| iconPath=", chargingConfig.iconPath, "| curPath=", chargingConfig.currentPath, "| voltPath=", chargingConfig.voltagePath)
    onVisibleChanged: debug.logDebug("[charging-speed] component visible=", batteryStatusIndicator.visible)

    Connections {
        target: batteryStatus
        onChargerStatusChanged: debug.logDebug("[charging-speed] chargerStatus=", batteryStatus.chargerStatus, "| isCharging=", batteryStatusIndicator.isCharging)
    }

    Connections {
        target: chargingConfig
        onDisplayModeChanged: debug.logDebug("[charging-speed] displayMode=", chargingConfig.displayMode)
        onIconPathChanged: debug.logDebug("[charging-speed] iconPath=", chargingConfig.iconPath)
        onSlowWattsChanged: debug.logDebug("[charging-speed] slowWatts=", chargingConfig.slowWatts)
        onFastWattsChanged: debug.logDebug("[charging-speed] fastWatts=", chargingConfig.fastWatts)
        onEnabledChanged: debug.logDebug("[charging-speed] enabled=", chargingConfig.enabled)
    }

    // Short charging status labels
    function statusLabel() {
        if (chargeSpeedTimer.fast) {
            return "Fast"
        }
        if (chargeSpeedTimer.slow) {
            return "Slow"
        }
        return "Normal"
    }

    function chargingSuffix() {
        if (!chargingConfig.enabled || !batteryStatusIndicator.isCharging) {
            return ""
        }
        if (chargingConfig.displayMode === 1) {
            return ""  // turtle/hare icon shown instead of text
        }
        if (chargingConfig.displayMode === 2) {
            return " " + statusLabel()  // slow / normal / fast text
        }
        // displayMode === 0: exact Watts, plain number
        if (chargeSpeedTimer.watts > 0) {
            var w = chargeSpeedTimer.watts
            return " " + (w >= 100 ? Math.round(w) : w.toFixed(1)) + "W"
        }
        return " " + statusLabel()
    }

    Timer {
        id: chargeSpeedTimer

        property double watts: 0
        property bool fast: false
        property bool slow: false
        property var currentHistory: []
        property bool samplePending: false

        running: chargingConfig.enabled && batteryStatusIndicator.isCharging && (!mcePowerSaveMode.active)
        repeat: true
        triggeredOnStart: true
        interval: chargingConfig.interval > 0 ? chargingConfig.interval : 4000

        onRunningChanged: {
            if (running) {
                currentHistory = []
            }
        }

        function parseValue(text) {
            var n = parseInt(text, 10)
            return isNaN(n) ? NaN : n
        }

        function commitSample(ampsUa, voltageUv) {
            samplePending = false
            if (isNaN(ampsUa) || isNaN(voltageUv) || voltageUv === 0 || ampsUa === 0) {
                return  // keep last value / fall back to text
            }
            // current_now is in microamperes, voltage_now in microvolts
            var amps = Math.abs(ampsUa) / 1000000
            currentHistory.push(amps)
            if (currentHistory.length > 5) {
                currentHistory.shift()
            }
            var sum = 0
            for (var i = 0; i < currentHistory.length; ++i) {
                sum += currentHistory[i]
            }
            var avgAmps = sum / currentHistory.length
            watts = avgAmps * (voltageUv / 1000000)
            fast = watts >= chargingConfig.fastWatts
            // "slow" is independent; set slow == fast to remove the in-between state.
            // slow is always strictly below fast so the two never overlap.
            slow = watts > 0 && watts <= chargingConfig.slowWatts && watts < chargingConfig.fastWatts
            debug.logDebug("[charging-speed] sample | watts=", watts.toFixed(2), "| fast=", fast, "| slow=", slow, "| slowWatts=", chargingConfig.slowWatts, "| fastWatts=", chargingConfig.fastWatts, "| displayMode=", chargingConfig.displayMode, "| isCharging=", batteryStatusIndicator.isCharging, "| iconPath=", chargingConfig.iconPath, "| speedVisible=", speedIcon.visible, "| speedStatus=", speedIcon.status)
        }

        function readVoltage(ampsUa, path) {
            if (!path) { samplePending = false; return }
            var vreq = new XMLHttpRequest
            vreq.onreadystatechange = function() {
                if (vreq.readyState === XMLHttpRequest.DONE) {
                    if (vreq.status === 200 || vreq.status === 0) {
                        commitSample(ampsUa, parseValue(vreq.responseText))
                    } else {
                        samplePending = false
                    }
                }
            }
            vreq.open("GET", "file://" + path, true)
            vreq.send()
        }

        function readCurrent() {
            var creq = new XMLHttpRequest
            creq.onreadystatechange = function() {
                if (creq.readyState === XMLHttpRequest.DONE) {
                    if (creq.status === 200 || creq.status === 0) {
                        var c = parseValue(creq.responseText)
                        if (!isNaN(c)) {
                            readVoltage(c, chargingConfig.voltagePath)
                            return
                        }
                    }
                    samplePending = false
                }
            }
            creq.open("GET", "file://" + chargingConfig.currentPath, true)
            creq.send()
        }

        onTriggered: {
            if (!samplePending) {
                samplePending = true
                readCurrent()
            }
        }
    }

    Item {
        id: chargeItem

        anchors.verticalCenter: parent.verticalCenter
        height: chargeCableIcon.height
        // assuming root item is in a container with 0 position being screen left edge
        width: chargeCableIcon.width + batteryStatusIndicator.x
        x: isCharging ? -extensionCord.width // normal charge cable starts at 0
                      : (-batteryStatusIndicator.x - width)
        clip: chargeCableAnim.running

        Behavior on x { NumberAnimation { id: chargeCableAnim; duration: 500; easing.type: Easing.InOutQuad } }

        Icon {
            id: chargeCableIcon

            source: "image://theme/icon-status-charge-cable"
            anchors.verticalCenter: parent.verticalCenter
            visible: isCharging || chargeCableAnim.running
            anchors.right: chargeItem.right
        }

        // some extra cord if the indicator needs to be indented
        Icon {
            id: extensionCord

            source: "image://theme/icon-status-charge-extension"
            anchors.verticalCenter: parent.verticalCenter
            visible: chargeCableIcon.visible
            anchors.right: chargeCableIcon.left
        }

        layer.enabled: usbPreparingMode
        layer.effect: ShaderEffect {
            property real pulse
            NumberAnimation on pulse {
                running: chargeItem.layer.enabled && chargeCableIcon.visible
                loops: Animation.Infinite
                from: 0.0
                to: 1.0
                duration: 1000
            }

            fragmentShader: "
                uniform sampler2D source;
                varying mediump vec2 qt_TexCoord0;
                uniform lowp float qt_Opacity;
                uniform mediump float pulse;
                const lowp float width = 0.2;
                const lowp float start = 0.0;
                // The end value is calculated from the SVG coordinates so that
                // the pulse stops at the cable connector
                const lowp float end = 16.816 / 24.0;
                const lowp float wavelength = 1.0;
                void main() {
                    lowp vec4 col = texture2D(source, qt_TexCoord0);
                    if ((mod(qt_TexCoord0.x - pulse, wavelength) < width)
                        && (qt_TexCoord0.x >= start) && (qt_TexCoord0.x < end)) {
                        col.rgba = vec4(0.0);
                    }
                    gl_FragColor = col * qt_Opacity;
                    return;
                }
            "
        }
    }

    Icon {
        id: batteryStatusIndicatorImage

        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, chargeItem.x + chargeItem.width)

        readonly property bool baseNameEquals: sourceValue.indexOf(source) === 0 || source.toString().indexOf(sourceValue) === 0
        property string sourceValue: {
            var name = "battery"
            if (isCharging) {
                name = "charge"
            } else if (batteryStatus.status == BatteryStatus.Low || batteryStatus.status == BatteryStatus.Empty) {
                name = "battery-warning"
            } else if (mcePowerSaveMode.active) {
                name = "powersave"
            }
            return "image://theme/icon-status-" + name
        }

        // delay updating state to coincide with cable animation touching the indicator
        onSourceValueChanged: statusChangeTimer.restart()
        Component.onCompleted: source = sourceValue // avoid binding in start

        Timer {
            id: statusChangeTimer

            interval: batteryStatusIndicatorImage.baseNameEquals ? 0 : chargeCableAnim.duration/2
            onTriggered: batteryStatusIndicatorImage.source = batteryStatusIndicatorImage.sourceValue
        }
    }

    Text {
        id: batteryStatusIndicatorText

        anchors {
            left: batteryStatusIndicatorImage.right
            leftMargin: Theme.paddingSmall
            verticalCenter: parent.verticalCenter
        }

        font {
            family: Theme.fontFamilyHeading
            pixelSize: Theme.fontSizeSmall
        }
        text: batteryStatus.chargePercentage < 0 ? "" : batteryStatus.chargePercentage + "%" + batteryStatusIndicator.chargingSuffix()
        color: !chargingConfig.enabled || !batteryStatusIndicator.isCharging
               ? batteryStatusIndicator.palette.primaryColor
               : chargeSpeedTimer.fast ? batteryStatusIndicator.palette.highlightColor
               : chargeSpeedTimer.slow ? Theme.secondaryColor
               : batteryStatusIndicator.palette.primaryColor
        Behavior on color { ColorAnimation { duration: 800 } }
    }

    Image {
        id: speedIcon

        visible: chargingConfig.enabled && (chargingConfig.displayMode === 1) && batteryStatusIndicator.isCharging
                source: "file://" + chargingConfig.iconPath + (chargeSpeedTimer.fast ? "hare.png" : "turtle.png")
        anchors {
            left: batteryStatusIndicatorText.right
            leftMargin: Theme.paddingSmall
            verticalCenter: parent.verticalCenter
        }
        width: Theme.iconSizeSmall
        height: Theme.iconSizeSmall
        sourceSize.width: Theme.iconSizeSmall
        sourceSize.height: Theme.iconSizeSmall
        Component.onCompleted: debug.logDebug("[charging-speed] speedIcon created | source=", speedIcon.source)
        onStatusChanged: debug.logDebug("[charging-speed] speedIcon status=", speedIcon.status, "| source=", speedIcon.source, "| visible=", speedIcon.visible, "| pos=", speedIcon.x, speedIcon.y, "| size=", speedIcon.width, speedIcon.height)
        onVisibleChanged: debug.logDebug("[charging-speed] speedIcon visible=", speedIcon.visible, "| displayMode=", chargingConfig.displayMode, "| isCharging=", batteryStatusIndicator.isCharging, "| enabled=", chargingConfig.enabled, "| iconPath=", chargingConfig.iconPath)
    }
}
