import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config
import qs.components
import qs.services

// A tray app's icon: click activates it, middle click its second action, right click its
// themed menu (modules/dropdowns/TrayMenu.qml). Tray.qml has one per app, in the bar or behind
// its arrow.
BarButton {
    id: item

    required property SystemTrayItem modelData

    implicitWidth: Theme.barTrayButtonWidth
    // its app's second action and its menu
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    tooltip: modelData.tooltipTitle || modelData.title || modelData.id
    active: Panels.dropdown === "traymenu" && Panels.dropdownScreen === QsWindow.window?.screen && Panels.trayItem === modelData
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) {
            modelData.activate();
        } else if (mouse.button === Qt.MiddleButton) {
            modelData.secondaryActivate();
        } else if (modelData.hasMenu) {
            // the reopen guard only applies to the same app's menu
            if (Panels.trayItem !== modelData)
                Panels.lastClosed = "";
            Panels.trayItem = modelData;
            const pos = item.mapToItem(null, item.width / 2, 0);
            Panels.toggleDropdown("traymenu", QsWindow.window.screen, pos.x + Theme.barMargin);
        }
    }

    TrayIcon {
        item: item.modelData
    }
}
