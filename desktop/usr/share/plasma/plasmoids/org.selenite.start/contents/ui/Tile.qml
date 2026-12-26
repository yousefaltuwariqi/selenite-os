import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

// One launchable entry, drawn either as a grid tile or as a row.
MouseArea {
    id: tile
    required property int index
    required property var model
    property var source        // the model that owns this row
    property Item menu
    property bool row: false
    property bool current: false
    property string caption: model.display ?? ""
    property string detail: ""
    property int iconSize: Kirigami.Units.iconSizes.medium
    readonly property bool dim: model.isSeparator === true

    // tiles rise one after another when the menu opens
    property bool rises: false
    property real low: 0
    opacity: 1 - low
    transform: Translate { y: 22 * tile.low }
    function rise() { if (rises && Kirigami.Units.longDuration > 1) { wave.stop(); low = 1; wave.start(); } }
    SequentialAnimation {
        id: wave
        PauseAnimation { duration: Math.min(tile.index, 17) * Kirigami.Units.longDuration * 0.07 }
        NumberAnimation { target: tile; property: "low"; to: 0; duration: Kirigami.Units.longDuration * 1.3; easing.type: Easing.OutCubic }
    }
    Component.onCompleted: if (menu && menu.app.expanded && Date.now() - menu.app.openedAt < 700) rise()   // the first time, tiles are made while the menu opens
    Connections { target: tile.menu ? tile.menu.app : null; function onExpandedChanged() { if (tile.menu.app.expanded) tile.rise(); } }

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    Accessible.name: caption
    Accessible.role: Accessible.ListItem
    function launch() { if (source.trigger(index, "", null) !== false) menu.close(); }
    onClicked: mouse => mouse.button === Qt.RightButton ? menu.openActions(tile, mouse.x, mouse.y) : launch()

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: 8
        color: Kirigami.Theme.textColor
        opacity: tile.pressed ? 0.14 : tile.containsMouse || tile.current ? 0.085 : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }
    ColumnLayout {
        visible: !tile.row
        anchors { fill: parent; margins: Kirigami.Units.smallSpacing }
        spacing: 5
        Item { Layout.fillHeight: true }
        Kirigami.Icon { source: tile.row ? null : tile.model.decoration; Layout.preferredWidth: tile.iconSize; Layout.preferredHeight: tile.iconSize; Layout.alignment: Qt.AlignHCenter; animated: false
            scale: tile.pressed ? 0.9 : tile.containsMouse ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack } } }
        PC3.Label { text: tile.caption; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; maximumLineCount: 1; font: Kirigami.Theme.smallFont }
        Item { Layout.fillHeight: true }
    }
    RowLayout {
        visible: tile.row
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        spacing: 12
        Kirigami.Icon { source: tile.row ? tile.model.decoration : null; Layout.preferredWidth: tile.iconSize; Layout.preferredHeight: tile.iconSize; animated: false }
        ColumnLayout {
            spacing: 0
            Layout.fillWidth: true
            PC3.Label { text: tile.caption; Layout.fillWidth: true; elide: Text.ElideRight; maximumLineCount: 1; textFormat: Text.PlainText }
            PC3.Label { text: tile.detail; visible: text.length > 0; Layout.fillWidth: true; elide: Text.ElideRight; maximumLineCount: 1; opacity: 0.62; font: Kirigami.Theme.smallFont; textFormat: Text.PlainText }
        }
    }
}
