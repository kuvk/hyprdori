import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components
import qs.services

// Settings > Bar: the bar's look, clock, weather, tray and player (General), and each module's
// options by the part of the bar it's in (Modules): on or off, hidden, on which monitors
ColumnLayout {
    id: barPage

    // the Settings window: its helpers (clamp, cycle, minutesText, ...) and shared state
    required property var settings
    // the module whose options are open in Modules, "" for none
    property string openModule: ""

    // Modules' drag: the dragged row, its module, the part it's from and its index there, how far
    // it's moved; where it would land: a part and an index in it (without the dragged row)
    property Item dragRow: null
    property string dragId: ""
    property string dragFrom: ""
    property int dragIndex: -1
    property real dragDy: 0
    property string dropPart: ""
    property int dropIndex: -1

    function partItem(id: string): Item {
        return parts.itemAt(["left", "center", "right"].indexOf(id));
    }

    // The part under the dragged row's middle: its own, or the other of the center and the right
    // side for one that can move there; off both, it stays in its own
    function dragMove(dy: real): void {
        dragDy = dy;
        const other = dragFrom === "center" ? "right" : "center";
        const candidates = Config.barMovable(dragId) ? [dragFrom, other] : [dragFrom];
        for (const id of candidates) {
            const target = partItem(id);
            // where its middle is, from its place in the layout and the pointer's way
            const y = dragRow.mapToItem(target, 0, dragRow.height / 2 - dragRow.shift + dy).y;
            if (y >= -6 && y <= target.height + 6) {
                dropPart = id;
                dropIndex = target.insertIndex(y, id === dragFrom ? dragIndex : -1);
                return;
            }
        }
        const own = partItem(dragFrom);
        dropPart = dragFrom;
        dropIndex = own.insertIndex(dragRow.mapToItem(own, 0, dragRow.height / 2 - dragRow.shift + dy).y, dragIndex);
    }

    function dragEnd(): void {
        const id = dragId, from = dragFrom, part = dropPart, index = dropIndex, was = dragIndex;
        dragRow = null;
        dragId = "";
        dragFrom = "";
        dragIndex = -1;
        dragDy = 0;
        dropPart = "";
        dropIndex = -1;
        if (id !== "" && (part !== from || index !== was))
            Config.moveBarModule(id, part, index);
    }

    Layout.fillWidth: true
    spacing: 12

    SettingsSection {
        title: "General"

        SettingRow {
            label: "Floating"

            Switch {
                checked: Config.barFloating
                onToggled: Config.barFloating = !Config.barFloating
            }
        }

        SettingRow {
            visible: Config.barFloating
            label: "Bar margin"

            Stepper {
                text: `${Config.barMargin} px`
                onStep: d => Config.barMargin = settings.clamp(Config.barMargin + d * 2, 0, 40)
            }
        }

        SettingRow {
            label: "Transparent"
            hint: Config.barTransparent ? "" : "Follows shell transparency"
            normalOnly: true

            Switch {
                checked: Config.barTransparent
                onToggled: Config.barTransparent = !Config.barTransparent
            }
        }

        SettingRow {
            label: "Clock"

            Stepper {
                text: Qt.formatDateTime(Time.date, Config.clockFormat)
                onStep: d => Config.clockFormat = settings.cycle(settings.clockFormats, Config.clockFormat, d)
            }
        }

        SettingRow {
            label: "Weather location"

            InputField {
                Layout.fillWidth: false
                implicitWidth: Math.round(220 * Theme.textScale)
                placeholder: "Automatic"
                text: Config.weatherLocation
                onEdited: value => Config.weatherLocation = value
            }
        }

        SettingRow {
            label: "Temperature unit"

            TextButton {
                text: Config.weatherFahrenheit ? "°F" : "°C"
                onClicked: Config.weatherFahrenheit = !Config.weatherFahrenheit
            }
        }

        SettingRow {
            label: "Tray icons"

            Stepper {
                text: Config.trayMonochrome ? "Monochrome" : (Config.trayTint ? "Tinted" : "Original")
                onStep: d => {
                    const modes = ["original", "tinted", "mono"];
                    const now = Config.trayMonochrome ? "mono" : (Config.trayTint ? "tinted" : "original");
                    const next = settings.cycle(modes, now, d);
                    Config.trayMonochrome = next === "mono";
                    Config.trayTint = next === "tinted";
                }
            }
        }

        SettingRow {
            label: "Tray apps in their own colors"

            InputField {
                Layout.fillWidth: false
                implicitWidth: Math.round(220 * Theme.textScale)
                placeholder: "App names, with commas"
                text: Config.trayKeepColors
                onEdited: value => Config.trayKeepColors = value
            }
        }

        SettingRow {
            label: "Player visualizer"

            Switch {
                checked: Config.cava
                onToggled: Config.cava = !Config.cava
            }
        }

        SettingRow {
            visible: Config.cava
            label: "Visualizer bars"

            Stepper {
                text: `${Config.cavaBars}`
                onStep: d => Config.cavaBars = settings.clamp(Config.cavaBars + d * 4, 8, 64)
            }
        }
    }

    // The bar's modules by the part of the bar they're in, a divider between the parts; one
    // module's options open at a time (BarModule). A module of the center or the right side is
    // dragged by its grip: in its own part the others move out of its way; one with an active
    // state (Config.barMovable) can go over to the other of those two parts, where an accent line
    // shows where it will land. Let go, the bar takes the new order.
    SettingsSection {
        title: "Modules"

        Repeater {
            id: parts

            model: [
                { id: "left", label: "Left" },
                { id: "center", label: "Center" },
                { id: "right", label: "Right" }
            ]

            ColumnLayout {
                id: part

                required property var modelData
                required property int index
                readonly property string partId: modelData.id

                // where a row whose middle is at `y` (in this part) would go: before every other
                // row whose middle is below it; `skip`, the dragged row's own index here, or -1
                function insertIndex(y: real, skip: int): int {
                    let to = 0;
                    for (let i = 0; i < rows.count; i++) {
                        const row = rows.itemAt(i);
                        if (i !== skip && row.y + row.height / 2 < y)
                            to++;
                    }
                    return to;
                }

                // how far the row at `i` moves out of the way of one dragged within this part
                function shiftFor(i: int): real {
                    if (barPage.dragFrom !== partId || barPage.dropPart !== partId || i === barPage.dragIndex)
                        return 0;
                    const from = barPage.dragIndex, to = barPage.dropIndex;
                    const room = rows.itemAt(from).height + spacing;
                    if (from < to && i > from && i <= to)
                        return -room;
                    if (to < from && i >= to && i < from)
                        return room;
                    return 0;
                }

                // the row the accent line goes above or below: one coming over from the other part
                readonly property bool landing: barPage.dropPart === partId && barPage.dragFrom !== partId

                Layout.fillWidth: true
                spacing: 12
                // over the other parts while one of its rows is dragged
                z: barPage.dragFrom === partId ? 1 : 0

                Separator {
                    visible: part.index > 0
                }

                Caption {
                    Layout.fillWidth: true
                    text: part.modelData.label
                    color: Theme.foreground
                }

                Repeater {
                    id: rows

                    model: Config.barOrdered(part.partId)

                    BarModule {
                        id: moduleRow

                        required property var modelData
                        required property int index

                        module: modelData
                        open: barPage.openModule === modelData.id
                        draggable: part.partId !== "left"
                        shift: barPage.dragId === modelData.id ? barPage.dragDy : part.shiftFor(index)
                        dropAbove: part.landing && barPage.dropIndex === index
                        dropBelow: part.landing && barPage.dropIndex === rows.count && index === rows.count - 1
                        onToggled: barPage.openModule = open ? "" : modelData.id
                        // only its name moves: an open one shuts first
                        onDragStarted: {
                            barPage.openModule = "";
                            barPage.dragRow = moduleRow;
                            barPage.dragId = modelData.id;
                            barPage.dragFrom = part.partId;
                            barPage.dragIndex = index;
                            barPage.dropPart = part.partId;
                            barPage.dropIndex = index;
                        }
                        onDragMoved: dy => barPage.dragMove(dy)
                        onDragEnded: barPage.dragEnd()
                    }
                }
            }
        }
    }
}
