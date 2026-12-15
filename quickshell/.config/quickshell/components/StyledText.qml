import QtQuick
import qs.config

// The shell's text. Plain text, never markup: much of what it shows comes from others (Wi-Fi and
// Bluetooth names, window and media titles, notifications), and Qt would draw text that looks like
// HTML as HTML, loading the pictures it names from the network. Markup is set where it's meant:
// a notification's body, the bar's tooltips.
Text {
    textFormat: Text.PlainText
    color: Theme.foreground
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
}
