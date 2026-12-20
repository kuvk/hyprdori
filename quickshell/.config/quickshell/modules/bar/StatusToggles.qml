import QtQuick
import qs.config
import qs.components
import qs.services

// The graphics mode, Stay Awake and Game icons. Stay Awake and Game show in one of two places by
// their state: in the bar while on (in their color), behind the tray's arrow while off (dimmed).
// The graphics icon is always behind the arrow, in its state's color. The bar holds one of these
// with `off` false, the tray's drawer one with `off` true.
Row {
    id: root

    // the bar it's in: which modules this monitor shows, the icon slot, its dropdowns
    required property var bar
    // true: the icons that are off; false: those that are on
    property bool off: false

    // The NVIDIA card: red running, bright cyan suspended (Hybrid), dimmed in Eco; behind the
    // arrow only. Click: the graphics dropdown
    BarButton {
        id: gpuButton

        sidePadding: root.bar.iconPadding
        visible: root.bar.shows("graphics") && Gpu.available && root.off
        active: root.bar.isOpen("gpu")
        tooltip: Gpu.tooltip
        onClicked: root.bar.toggle("gpu", gpuButton)

        Icon {
            font.pixelSize: Theme.barIconSize
            width: root.bar.iconSlot
            text: Icons.gpu
            color: Hues.gpu
        }
    }

    BarButton {
        sidePadding: root.bar.iconPadding
        visible: root.bar.shows("stayAwake") && System.stayAwake !== root.off
        tooltip: System.stayAwake ? "Allow Idle Lock & Screensaver" : "Stay Awake"
        onClicked: System.stayAwake = !System.stayAwake

        Icon {
            font.pixelSize: Theme.barIconSize
            width: root.bar.iconSlot
            text: Icons.coffee
            color: Hues.stayAwake
        }
    }

    // Game: the rocket, magenta while on. Click: Game on or off
    BarButton {
        sidePadding: root.bar.iconPadding
        visible: root.bar.shows("workGame") && System.gamemode !== root.off
        tooltip: System.modeLabel
        onClicked: System.toggleMode()

        Icon {
            font.pixelSize: Theme.barIconSize
            width: root.bar.iconSlot
            text: Icons.rocket
            color: Hues.mode
        }
    }
}
