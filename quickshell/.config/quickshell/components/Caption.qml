import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services

// A section's label in a dropdown or Settings: small capitals, bold, the text color darkened.
// A state the section is in follows its title after a colon, as written: "DNS: Encrypted".
StyledText {
    id: caption

    // the state after the title, empty for none
    property string detail: ""

    color: Theme.labelText
    font.capitalization: Font.AllUppercase
    font.pixelSize: Theme.captionSize
    font.weight: Font.Bold
    font.letterSpacing: 1.2
    // Room for the detail, which is drawn after the title rather than in its text. A detail that
    // comes later (DNS turning encrypted) doesn't make a layout widen a Text by itself, and the
    // title was elided away to make room: the width is asked for, and nothing is elided meanwhile.
    elide: detail !== "" ? Text.ElideNone : Text.ElideRight
    rightPadding: detail !== "" ? detailLabel.implicitWidth : 0
    Layout.preferredWidth: detail !== "" ? Math.ceil(titleMetrics.advanceWidth) + leftPadding + rightPadding : -1

    TextMetrics {
        id: titleMetrics

        font: caption.font
        text: caption.text
    }

    StyledText {
        id: detailLabel

        // the title's spacing after its last letter would leave a gap before the colon
        x: caption.leftPadding + caption.contentWidth - caption.font.letterSpacing
        anchors.baseline: caption.baseline
        visible: caption.detail !== ""
        text: `: ${caption.detail}`
        color: caption.color
        font.pixelSize: caption.font.pixelSize
        font.weight: caption.font.weight
        font.letterSpacing: 0.4
    }
}
