import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Polkit
import qs.config
import qs.components
import qs.services
import qs.modules.network

// The session's polkit agent: the password asked for when a program wants to do something as
// root through polkit (pkexec, a disk to mount, a service to change), in the shell's look,
// centered on the focused screen over the same dimmed background as the Wi-Fi QR card. What
// asks is polkit's own description of the action, from the system's policy files. Esc, Cancel or
// a click beside it refuses; a wrong password is said, and the field is cleared for another try.
NetworkOverlay {
    id: root

    readonly property AuthFlow flow: agent.flow
    property string error: ""

    PolkitAgent {
        id: agent
    }

    shown: agent.isActive && flow !== null
    screen: Panels.focusedScreen
    layerName: "quickshell-polkit"
    onCloseRequested: flow?.cancelAuthenticationRequest()

    onShownChanged: {
        error = "";
        password.text = "";
        // after the overlay gives its own item the keyboard
        if (shown)
            Qt.callLater(() => Qt.callLater(() => password.takeFocus()));
    }

    function submit(): void {
        if (!flow?.isResponseRequired || password.text === "")
            return;
        error = "";
        flow.submit(password.text);
        password.text = "";
    }

    Connections {
        target: root.flow

        function onAuthenticationFailed(): void {
            root.error = "Wrong password";
            password.takeFocus();
        }
    }

    ColumnLayout {
        Layout.preferredWidth: 360
        spacing: 14

        Icon {
            Layout.alignment: Qt.AlignHCenter
            text: Icons.lock
            color: Theme.accent
            font.pixelSize: Theme.iconSize * 2
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: "AUTHENTICATION REQUIRED"
            color: Theme.subtext
            font.pixelSize: Theme.smallSize
            font.weight: Font.Bold
            font.letterSpacing: 2
        }

        StyledText {
            Layout.fillWidth: true
            text: root.flow?.message ?? ""
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.flow?.actionId ?? ""
            color: Theme.dimText
            font.pixelSize: Theme.smallSize
            wrapMode: Text.WrapAnywhere
            horizontalAlignment: Text.AlignHCenter
        }

        InputField {
            id: password

            placeholder: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
            password: !(root.flow?.responseVisible ?? false)
            enabled: root.flow?.isResponseRequired ?? false
            onAccepted: root.submit()
            onCanceled: root.flow?.cancelAuthenticationRequest()
        }

        // PAM's own messages (a fingerprint reader's prompt, an account locked out), then ours
        StyledText {
            Layout.fillWidth: true
            readonly property string supplementary: root.flow?.supplementaryMessage ?? ""
            visible: text !== ""
            text: root.error || supplementary
            color: root.error !== "" || root.flow?.supplementaryIsError ? Theme.red : Theme.subtext
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 8

            TextButton {
                text: "Cancel"
                onClicked: root.flow?.cancelAuthenticationRequest()
            }

            TextButton {
                text: "Authenticate"
                primary: true
                enabled: password.enabled && password.text !== ""
                onClicked: root.submit()
            }
        }
    }
}
