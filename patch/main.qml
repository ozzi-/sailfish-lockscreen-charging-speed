import QtQuick 2.0
import Sailfish.Silica 1.0
import Sailfish.Lipstick 1.0
import org.nemomobile.configuration 1.0

// Patchmanager detail page for "Lockscreen charging speed".
// The settings here map to the same ConfigurationGroup that the patched
// BatteryStatusIndicator.qml reads at runtime.
Page {
    id: page

    ConfigurationGroup {
        id: settings
        path: "/apps/patchmanager/charging-speed"
        property bool enabled: true
        property int displayMode: 0
        property int slowWatts: 6
        property int fastWatts: 10
        property int interval: 4000
        property string iconPath: "/usr/share/patchmanager/patches/sailfish-lockscreen-charging-speed/"
        property string debugLog: ""
    }

    // Force the debug log text to re-evaluate every second so it picks up new
    // entries written by the running battery component.
    property bool _refresh: false
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: page._refresh = !page._refresh
    }

    // Point the runtime BatteryStatusIndicator at the real patch folder, whatever
    // name the installer used (e.g. manual = charging-speed, pm2 = the repo slug).
    function setIconPath() {
        var u = Qt.urlToLocalFile(Qt.resolvedUrl("hare.png"))   // .../<folder>/hare.png
        var i = u.lastIndexOf("/")
        var dir = u.substring(0, i + 1)
        if (dir !== settings.iconPath) {
            settings.iconPath = dir
        }
    }

    Component.onCompleted: setIconPath()

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width
            spacing: 0

            PageHeader { title: "Charging speed" }

            TextSwitch {
                text: "Enabled"
                description: "Show charging speed on the battery indicator while a cable is connected."
                checked: settings.enabled
                onCheckedChanged: settings.enabled = checked
            }

            ComboBox {
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                label: "Show as"
                description: "Exact Watts, status label, or icons."
                currentIndex: settings.displayMode
                onValueChanged: settings.displayMode = currentIndex
                menu: ContextMenu {
                    MenuItem { text: "Exact Watts" }
                    MenuItem { text: "Icons" }
                    MenuItem { text: "Status label" }
                }
            }

            SectionHeader { text: "Preview" }

            SilicaItem {
                width: parent.width
                height: Theme.itemSizeSmall
                BatteryStatusIndicator {
                    id: preview
                    anchors.left: parent.left
                    anchors.leftMargin: 30
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                topPadding: Theme.paddingMedium
                wrapMode: Text.WordWrap
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                text: "Note: this live preview only shows the charging speed (e.g. \"42% 12.4W\") while a charger is actually connected and charging. When unplugged or full it shows just the battery percentage. The same indicator appears on the lockscreen and status bar."
            }

            SectionHeader {
                text: "Fast charge threshold"
                visible: settings.displayMode !== 0
            }

            Slider {
                width: parent.width
                visible: settings.displayMode !== 0
                minimumValue: 4
                maximumValue: 30
                stepSize: 1
                value: settings.fastWatts
                label: "Watts to count as fast"
                valueText: Math.round(value) + " W"
                onReleased: {
                    settings.fastWatts = Math.round(value)
                    // slow must not exceed fast (equal allowed -> removes the middle state)
                    if (settings.slowWatts > settings.fastWatts) {
                        settings.slowWatts = settings.fastWatts
                    }
                    // explicit: the slow slider's value binding may have been
                    // dropped by an earlier drag, so force it down to match
                    if (slowSlider.value > settings.fastWatts) {
                        slowSlider.value = settings.fastWatts
                    }
                }
            }

            SectionHeader {
                text: "Slow charge threshold"
                visible: settings.displayMode === 2
            }

            Slider {
                id: slowSlider
                width: parent.width
                visible: settings.displayMode === 2
                minimumValue: 1
                maximumValue: settings.fastWatts
                stepSize: 1
                value: Math.min(settings.slowWatts, settings.fastWatts)
                label: "Watts to count as slow"
                valueText: Math.round(value) + " W"
                onReleased: settings.slowWatts = Math.round(value)
            }

            SectionHeader { text: "Refresh interval" }

            Slider {
                width: parent.width
                minimumValue: 1000
                maximumValue: 15000
                stepSize: 500
                value: settings.interval
                label: "Read interval"
                valueText: (value / 1000) + " s"
                onReleased: settings.interval = Math.round(value)
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                text: "Display modes: Exact Watts (plain number — no thresholds shown here), Status label (Slow / Normal / Fast), or Icons (turtle below fast, hare at/above). Threshold sliders appear only where they matter: in Status-label mode both are shown, in Icons mode only fast, and in Exact-Watts mode neither. Slow cannot exceed fast (set them equal to remove the middle state); fast has a 4 W minimum. The wattage is read from /sys/class/power_supply/battery/current_now and voltage_now every few seconds and only while charging, so it uses almost no CPU and nothing when unplugged. All settings persist across reboots."
            }

            // ---- DEBUG only: on-screen log written by the running battery component ---
            SectionHeader { text: "Debug log" }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                text: "This log is written live by the running battery component while charging. If it stays EMPTY, the patch was not applied inside lipstick (the settings page itself always loads regardless). Refresh by reopening, or tap Clear to empty."
            }

            TextArea {
                id: debugLogArea
                width: parent.width - 2 * Theme.horizontalPageMargin
                anchors.horizontalCenter: parent.horizontalCenter
                readOnly: true
                font.family: "monospace"
                font.pixelSize: Theme.fontSizeExtraSmall
                text: settings.debugLog + (page._refresh ? "" : "")
            }

            Row {
                width: parent.width
                spacing: Theme.paddingMedium
                x: Theme.horizontalPageMargin
                Button {
                    text: "Clear log"
                    onClicked: settings.debugLog = ""
                }
                Button {
                    text: "Refresh"
                    onClicked: page._refresh = !page._refresh
                }
            }
        }
    }
}
