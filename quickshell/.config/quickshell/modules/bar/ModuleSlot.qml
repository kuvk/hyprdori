import QtQuick
import Quickshell.Services.SystemTray
import qs.config
import qs.components
import qs.services

// One module of the bar's center or right side, by its id in Config.barModules (the clock aside,
// which Bar.qml holds). On the right: in the bar (`hidden` false), or in the arrow's drawer while
// Hidden in Settings > Bar > Modules (`hidden` true); the bar builds one of each in
// barOrdered("right")'s order in both places (Bar.qml, ArrowDrawer), and only the one where the
// module shows exists. In the center (`inCenter`), beside the clock: Hidden, its slot is shut
// until the center is hovered (Bar.centerOpen). Either way, Hidden with Reveal when active, it
// slides out as it turns active and back in after; it slides out from the clock's or the arrow's
// side (`towardLeft`).
Item {
    id: root

    required property string moduleId
    // the bar it's in: where this monitor shows each module, the icon slot, its dropdowns, the
    // center's hover
    required property var bar
    property bool hidden: false
    property bool inCenter: false
    // left of the clock or the arrow: it slides out toward the left
    property bool towardLeft: false
    // its slot opens and shuts with an animation: in the center, or the bar's one of a module
    // hidden with Reveal when active
    readonly property bool slides: inCenter || (!hidden && Config.barTucked.includes(moduleId) && Config.barRevealActive.includes(moduleId))
    // its icon: a step smaller beside the clock (Theme.barSmallIconSize), the status icons' size on
    // the right
    readonly property int iconSize: inCenter ? Theme.barSmallIconSize : Theme.barIconSize

    // where it shows, and while it has something to show
    readonly property bool shown: {
        if (inCenter ? !bar.shows(moduleId) : !bar.placed(moduleId, hidden))
            return false;
        switch (moduleId) {
        case "layout":
            return Hypr.layout !== "";
        case "tray":
            return SystemTray.items.values.length > 0;
        case "media":
            return Media.active !== null && Media.label !== "";
        case "graphics":
            return Gpu.available;
        case "battery":
            return Battery.available;
        }
        return true;
    }

    // as wide as its module, nothing while it isn't shown or is hidden in a shut center; sliding,
    // the module stays until its slot has closed
    implicitWidth: !shown || (inCenter && bar.tucked(moduleId) && !bar.centerOpen) ? 0 : loader.implicitWidth
    implicitHeight: Theme.barHeight
    visible: implicitWidth > 0
    clip: slides

    Behavior on implicitWidth {
        enabled: root.slides

        NumberAnimation {
            duration: Theme.animDuration * 2
            easing.type: Easing.OutCubic
        }
    }

    Loader {
        id: loader

        active: root.shown || root.implicitWidth > 0
        anchors.right: root.towardLeft ? parent.right : undefined
        anchors.left: root.towardLeft ? undefined : parent.left
        sourceComponent: ({
            layout: layout,
            weather: weather,
            media: media,
            tray: tray,
            screenshot: screenshot,
            recording: recording,
            stayAwake: stayAwake,
            workGame: workGame,
            graphics: graphics,
            audio: audio,
            bluetooth: bluetooth,
            network: network,
            battery: battery,
            displays: displays,
            controlCenter: controlCenter,
            power: power
        })[root.moduleId] ?? null
    }

    // in the center, hovering it keeps the center open, as hovering the clock does
    HoverHandler {
        id: hover

        enabled: root.inCenter
        onHoveredChanged: root.bar.centerHover(hovered)
    }

    Component.onDestruction: if (hover.hovered) bar.centerHover(false)

    Component {
        id: layout

        BarButton {
            tooltip: `Keyboard layout\n${Hypr.layoutName || Hypr.layout}`
            onClicked: Hypr.nextLayout()

            // muted while hidden (shown by hovering the clock); in the text color in the bar or
            // revealed while active
            BarText {
                text: Hypr.layout
                color: root.bar.tucked("layout") ? Hues.off : Theme.foreground
            }
        }
    }

    Component {
        id: weather

        BarButton {
            id: weatherButton

            active: root.bar.isOpen("weather")
            tooltip: Weather.ready ? `${Weather.description}\nFeels like ${Weather.feelsLike}${Weather.unit}\n${Weather.location}` : "Weather not fetched yet"
            onClicked: root.bar.toggle("weather", weatherButton)

            Icon {
                font.pixelSize: root.iconSize
                text: Weather.icon
                color: Hues.weather
            }

            // before the first fetch: the icon dimmed (Hues.weather) and no temperature
            BarText {
                text: Weather.ready ? `${Weather.temp}°` : "–°"
                color: Weather.ready ? Theme.foreground : Hues.off
            }
        }
    }

    Component {
        id: media

        MediaWidget {
            bar: root.bar
        }
    }

    // the tray apps' icons
    Component {
        id: tray

        Row {
            Repeater {
                model: SystemTray.items

                TrayButton {}
            }
        }
    }

    // Screenshot: a frame, dimmed, in the text color while one is taken (from the click to the
    // notification). Click: a monitor; right click: a window; middle click: a selection
    // (hyprdori-screenshot)
    Component {
        id: screenshot

        BarButton {
            sidePadding: root.bar.iconPadding
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            tooltip: "Screenshot\nClick: a monitor\nRight-click: a window\nMiddle-click: a selection"
            onClicked: mouse => System.screenshot(mouse.button === Qt.RightButton ? "window" : mouse.button === Qt.MiddleButton ? "region" : "output")

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Icons.screenshot
                color: Hues.screenshot
            }
        }
    }

    // Screen recording: the dot, dimmed, red while one runs. Click: a monitor; right click: a
    // window; middle click: a selection (hyprdori-record); any click while recording: stop
    Component {
        id: recording

        BarButton {
            sidePadding: root.bar.iconPadding
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            tooltip: System.recording ? "Stop Recording" : "Record Screen\nClick: a monitor\nRight-click: a window\nMiddle-click: a selection"
            onClicked: mouse => {
                if (System.recording)
                    System.stopRecording();
                else
                    System.record(mouse.button === Qt.RightButton ? "window" : mouse.button === Qt.MiddleButton ? "region" : "output");
            }

            Icon {
                // a full circle: a step smaller than the icons around it
                font.pixelSize: root.inCenter ? Theme.barSmallestIconSize : Theme.barSmallIconSize
                width: root.bar.iconSlot
                text: Icons.recording
                color: Hues.recording
            }
        }
    }

    Component {
        id: stayAwake

        BarButton {
            sidePadding: root.bar.iconPadding
            tooltip: System.stayAwake ? "Allow Idle Lock & Screensaver" : "Stay Awake"
            onClicked: System.stayAwake = !System.stayAwake

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Icons.coffee
                color: Hues.stayAwake
            }
        }
    }

    // Game: the rocket, magenta while on. Click: Game on or off
    Component {
        id: workGame

        BarButton {
            sidePadding: root.bar.iconPadding
            tooltip: System.modeLabel
            onClicked: System.toggleMode()

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Icons.rocket
                color: Hues.mode
            }
        }
    }

    // The NVIDIA card: red running, bright cyan suspended (Hybrid), dimmed in Eco.
    // Click: the graphics dropdown
    Component {
        id: graphics

        BarButton {
            id: gpuButton

            sidePadding: root.bar.iconPadding
            active: root.bar.isOpen("gpu")
            tooltip: Gpu.tooltip
            onClicked: root.bar.toggle("gpu", gpuButton)

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Icons.gpu
                color: Hues.gpu
            }
        }
    }

    Component {
        id: audio

        BarButton {
            id: audioButton

            sidePadding: root.bar.iconPadding
            active: root.bar.isOpen("audio")
            tooltip: `${Audio.muted ? "Muted" : `Volume ${Math.round(Audio.volume * 100)}%`}\n${Audio.nodeName(Audio.sink)}`
            // right click: audio off or on (Audio.toggleAudio: the microphone too)
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button === Qt.RightButton ? Audio.toggleAudio() : root.bar.toggle("audio", audioButton)
            onWheel: wheel => Audio.setVolume(Audio.sink, Audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Audio.icon
                color: Hues.audio
            }
        }
    }

    Component {
        id: bluetooth

        BarButton {
            id: btButton

            sidePadding: root.bar.iconPadding
            active: root.bar.isOpen("bluetooth")
            tooltip: !Bluetooth.enabled ? "Bluetooth\nOff" : Bluetooth.connected.length > 0 ? `Bluetooth\n${Bluetooth.connected.map(d => d.name).join("\n")}` : "Bluetooth\nOn, nothing connected"
            // right click: Bluetooth on or off
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button === Qt.RightButton ? Bluetooth.toggle() : root.bar.toggle("bluetooth", btButton)

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: !Bluetooth.enabled ? Icons.bluetoothOff : (Bluetooth.connected.length > 0 ? Icons.bluetoothConnected : Icons.bluetooth)
                color: Hues.bluetooth
            }
        }
    }

    Component {
        id: network

        BarButton {
            id: netButton

            sidePadding: root.bar.iconPadding
            active: root.bar.isOpen("network")
            tooltip: Network.tooltip
            onClicked: root.bar.toggle("network", netButton)

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Network.icon
                // disabled color when Wi-Fi is off, like Bluetooth
                color: Hues.network
            }
        }
    }

    Component {
        id: battery

        BarButton {
            id: batteryButton

            sidePadding: root.bar.iconPadding
            active: root.bar.isOpen("battery")
            tooltip: Battery.summary.split(" · ").join("\n")
            onClicked: root.bar.toggle("battery", batteryButton)

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Battery.icon
                color: Hues.battery
            }
        }
    }

    // the one that exists is the Displays key's (Bar.toggleDisplays)
    Component {
        id: displays

        BarButton {
            id: displaysButton

            sidePadding: root.bar.iconPadding
            active: root.bar.isOpen("displays")
            tooltip: "Displays"
            onClicked: root.bar.toggle("displays", displaysButton)
            Component.onCompleted: root.bar.displaysButton = displaysButton
            Component.onDestruction: if (root.bar.displaysButton === displaysButton) root.bar.displaysButton = null

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Icons.display
                color: Hues.system
            }
        }
    }

    Component {
        id: controlCenter

        BarButton {
            sidePadding: root.bar.iconPadding
            active: Panels.controlCenter && Panels.overlayScreen === root.bar.screen
            tooltip: `Control Center\nNotifications: ${Notifs.count}${Notifs.dnd ? "\nDo not disturb" : ""}`
            // right click: Do not disturb on or off
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button === Qt.RightButton ? (Notifs.dnd = !Notifs.dnd) : Panels.toggleControlCenter()

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Icons.sliders
                color: Hues.notifications

                // Unread notifications
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: -4
                    anchors.topMargin: -1
                    width: 7
                    height: 7
                    radius: 4
                    color: Theme.accent
                    visible: Notifs.count > 0 && !Notifs.dnd
                }
            }
        }
    }

    Component {
        id: power

        BarButton {
            sidePadding: root.bar.iconPadding
            active: Panels.powerMenu
            tooltip: "Power Menu"
            onClicked: Panels.togglePowerMenu()

            Icon {
                font.pixelSize: root.iconSize
                width: root.bar.iconSlot
                text: Icons.power
                color: Hues.power
            }
        }
    }
}
