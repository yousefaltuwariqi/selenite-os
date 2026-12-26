import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "moon.js" as Moon

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#0B1115"
    readonly property real u: Math.max(0.75, Math.min(width / 1920, height / 1080))
    readonly property color ink: "#0B1115"
    readonly property color pearl: "#E6EEEC"
    readonly property color lume: "#9FE8C5"
    property real phase: Moon.phase(new Date())
    property int userIndex: Math.max(0, userModel.lastIndex)
    property int sessionIndex: Math.max(0, sessionModel.lastIndex)
    property string status: ""

    function submit() { status = ""; sddm.login(users.currentItem ? users.currentItem.login : nameField.text, password.text, sessionIndex); }
    Connections {
        target: sddm
        function onLoginFailed() { root.status = "That password didn\u2019t work. Try again."; password.selectAll(); password.forceActiveFocus(); shake.restart(); }
        function onLoginSucceeded() { root.status = ""; }
    }

    Image { anchors.fill: parent; source: "file:///usr/share/selenite/scenes/night.jpg"; fillMode: Image.PreserveAspectCrop; sourceSize.width: root.width }
    Item {
        width: 200 * root.u; height: width
        x: root.width * 0.285 - width / 2; y: root.height * 0.235 - height / 2
        Image { anchors.centerIn: parent; width: parent.width * 4.6; height: width; source: "file:///usr/share/selenite/scenes/halo-night.png"; opacity: 0.36 * Moon.illumination(root.phase) }
        Image { anchors.fill: parent; source: "file:///usr/share/selenite/moon/phase-" + ("0" + Moon.frame(root.phase)).slice(-2) + ".png"; mipmap: true }
    }
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0.45; color: "transparent" } GradientStop { position: 1; color: "#A0060B0E" } } }

    // clock, lower left, on the dunes
    ColumnLayout {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 72 * root.u; bottomMargin: 64 * root.u }
        spacing: -4 * root.u
        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: parent.now = new Date() }
        Text { text: Qt.formatTime(parent.now, Qt.locale().timeFormat(Locale.ShortFormat)); color: root.pearl; font { family: "Figtree"; pixelSize: 108 * root.u; weight: Font.Medium; letterSpacing: -2 } }
        Text { text: Qt.formatDate(parent.now, "dddd, d MMMM"); color: root.pearl; opacity: 0.86; font { family: "Figtree"; pixelSize: 25 * root.u } }
        Text { topPadding: 14 * root.u; text: Moon.name(root.phase) + ", " + Math.round(Moon.illumination(root.phase) * 100) + "% lit"; color: root.lume; font { family: "Figtree"; pixelSize: 17 * root.u } }
    }

    // sign-in card
    Rectangle {
        id: card
        width: 400 * root.u; height: form.implicitHeight + 64 * root.u
        anchors { verticalCenter: parent.verticalCenter; horizontalCenter: parent.horizontalCenter }
        radius: 18 * root.u
        color: "#D9131B20"
        border { width: 1; color: "#24E6EEEC" }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 9; duration: 45 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -7; duration: 70 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 80 }
        }
        ColumnLayout {
            id: form
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 32 * root.u }
            spacing: 14 * root.u
            ListView {
                id: users
                Layout.fillWidth: true
                Layout.preferredHeight: 152 * root.u
                visible: count > 0
                orientation: ListView.Horizontal
                snapMode: ListView.SnapOneItem
                highlightRangeMode: ListView.StrictlyEnforceRange
                clip: true
                model: userModel
                currentIndex: root.userIndex
                delegate: Item {
                    required property string name
                    required property string realName
                    required property string icon
                    readonly property string login: name
                    width: users.width; height: users.height
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 12 * root.u
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 96 * root.u; Layout.preferredHeight: width
                            radius: width / 2
                            color: "#22323A"
                            border { width: 2; color: root.lume }
                            Text { anchors.centerIn: parent; text: (realName || name).charAt(0).toUpperCase(); color: root.lume; font { family: "Figtree"; pixelSize: 42 * root.u; weight: Font.DemiBold } }
                        }
                        Text { Layout.alignment: Qt.AlignHCenter; text: realName || name; color: root.pearl; font { family: "Figtree"; pixelSize: 23 * root.u; weight: Font.DemiBold } }
                    }
                }
            }
            RowLayout {
                visible: users.count > 1
                Layout.alignment: Qt.AlignHCenter
                Repeater { model: users.count; delegate: Rectangle { required property int index; width: 26 * root.u; height: 5 * root.u; radius: 3; color: root.pearl; opacity: users.currentIndex === index ? 0.9 : 0.25; TapHandler { onTapped: users.currentIndex = index } } }
            }
            component Field: TextField {
                Layout.fillWidth: true
                Layout.preferredHeight: 46 * root.u
                color: root.pearl
                placeholderTextColor: "#8FA2A6"
                selectionColor: root.lume; selectedTextColor: root.ink
                leftPadding: 16 * root.u
                font { family: "Figtree"; pixelSize: 17 * root.u }
                background: Rectangle { radius: 10 * root.u; color: "#0F171C"; border { width: parent.activeFocus ? 2 : 1; color: parent.activeFocus ? root.lume : "#33454E" } }
            }
            Field { id: nameField; visible: users.count === 0; placeholderText: "User name"; onAccepted: password.forceActiveFocus() }
            RowLayout {
                spacing: 8 * root.u
                Field { id: password; placeholderText: "Password"; echoMode: TextInput.Password; focus: true; onAccepted: root.submit() }
                Button {
                    Layout.preferredWidth: 46 * root.u; Layout.preferredHeight: 46 * root.u
                    Accessible.name: "Sign in"
                    onClicked: root.submit()
                    background: Rectangle { radius: 10 * root.u; color: parent.down ? "#7FD6B1" : root.lume }
                    contentItem: Text { text: "\u2192"; color: root.ink; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font { family: "Figtree"; pixelSize: 24 * root.u; weight: Font.DemiBold } }
                }
            }
            Text { Layout.fillWidth: true; Layout.minimumHeight: 20 * root.u; horizontalAlignment: Text.AlignHCenter; text: root.status || (keyboard.capsLock ? "Caps Lock is on" : ""); color: root.status ? "#FF9A8F" : "#F2B866"; font { family: "Figtree"; pixelSize: 15 * root.u } }
        }
    }

    component Quiet: Button {
        id: q
        padding: 12 * root.u
        contentItem: Text { text: q.text; color: root.pearl; opacity: q.hovered ? 1 : 0.8; font { family: "Figtree"; pixelSize: 16 * root.u } }
        background: Rectangle { radius: 8 * root.u; color: root.pearl; opacity: q.down ? 0.16 : q.hovered ? 0.10 : 0 }
    }
    RowLayout {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 56 * root.u; bottomMargin: 56 * root.u }
        spacing: 4 * root.u
        Quiet {
            id: sessionButton
            visible: sessions.count > 1
            text: sessions.currentName
            onClicked: sessionMenu.open()
            Popup {
                id: sessionMenu
                y: -height - 8; x: sessionButton.width - width; padding: 6
                background: Rectangle { radius: 12; color: "#F0131B20"; border { width: 1; color: "#24E6EEEC" } }
                contentItem: Column {
                    Repeater {
                        id: sessions
                        model: sessionModel
                        property string currentName: ""
                        delegate: Quiet {
                            required property int index
                            required property string name
                            text: name
                            width: 280 * root.u
                            onClicked: { root.sessionIndex = index; sessionMenu.close(); }
                            readonly property bool chosen: root.sessionIndex === index
                            onChosenChanged: if (chosen) sessions.currentName = name
                            Component.onCompleted: if (chosen) sessions.currentName = name
                        }
                    }
                }
            }
        }
        Quiet { text: "Sleep"; visible: sddm.canSuspend; onClicked: sddm.suspend() }
        Quiet { text: "Restart"; visible: sddm.canReboot; onClicked: sddm.reboot() }
        Quiet { text: "Shut down"; visible: sddm.canPowerOff; onClicked: sddm.powerOff() }
    }
    Component.onCompleted: password.forceActiveFocus()
}
