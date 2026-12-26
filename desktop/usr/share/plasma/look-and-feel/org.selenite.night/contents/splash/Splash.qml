import QtQuick
// The same moon the boot splash fills, now full, fading into the desktop.
Rectangle {
    id: root
    property int stage
    color: "#0B1115"
    Image {
        id: moon
        anchors.centerIn: parent
        width: 220; height: 220
        source: "file:///usr/share/plymouth/themes/selenite/moon-40.png"
        opacity: root.stage >= 5 ? 0 : 1
        scale: root.stage >= 5 ? 1.12 : 1
        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.InCubic } }
        Behavior on scale { NumberAnimation { duration: 500; easing.type: Easing.InCubic } }
    }
}
