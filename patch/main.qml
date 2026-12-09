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
        property bool showWatts: true
        property int fastWatts: 7
        property int interval: 4000
    }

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

            SectionHeader { text: "Preview" }

            SilicaItem {
                width: parent.width
                height: Theme.itemSizeSmall
                BatteryStatusIndicator {
                    id: preview
                    anchors.left: parent.left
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

            TextSwitch {
                text: "Exact Watts"
                description: "Show the live wattage (e.g. \"12.4W\"). When off, show \"Charging\" / \"Fast\" instead."
                checked: settings.showWatts
                onCheckedChanged: settings.showWatts = checked
            }

            SectionHeader { text: "Fast charge threshold" }

            Slider {
                width: parent.width
                minimumValue: 1
                maximumValue: 30
                stepSize: 1
                value: settings.fastWatts
                label: "Watts to count as fast"
                valueText: settings.fastWatts + " W"
                onReleased: settings.fastWatts = Math.round(value)
            }

            SectionHeader { text: "Refresh interval" }

            Slider {
                width: parent.width
                minimumValue: 1000
                maximumValue: 15000
                stepSize: 500
                value: settings.interval
                label: "Read interval"
                valueText: (settings.interval / 1000) + " s"
                onReleased: settings.interval = Math.round(value)
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                color: Theme.secondaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                text: "The wattage is read from /sys/class/power_supply/battery/current_now and voltage_now every few seconds and only while charging, so it uses almost no CPU and nothing when unplugged. A long battery icon also signals fast charging."
            }
        }
    }
}
