/* Selenite Start. The launcher models come from KDE's Kicker plugin.
   SPDX-License-Identifier: GPL-2.0-or-later */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami
import "../code/moon.js" as Moon

PlasmoidItem {
    id: root

    readonly property bool eclipse: Plasmoid.configuration.eclipse
    property real phase: Moon.phase(new Date())
    readonly property string phaseName: Moon.name(phase)
    readonly property int lit: Math.round(Moon.illumination(phase) * 100)
    property string query: ""

    readonly property Kicker.RootModel rootModel: Kicker.RootModel {
        autoPopulate: false
        appletInterface: root
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: true
        Component.onCompleted: {
            favoritesModel.initForClient("org.selenite.start.favorites.instance-" + Plasmoid.id);
            if (!Plasmoid.configuration.favoritesReady) {
                if (favoritesModel.count < 1) favoritesModel.portOldFavorites(Plasmoid.configuration.favorites);
                Plasmoid.configuration.favoritesReady = true;
            }
            refresh();
        }
    }
    readonly property Kicker.RunnerModel runnerModel: Kicker.RunnerModel {
        appletInterface: root
        mergeResults: true
        favoritesModel: root.rootModel.favoritesModel
        query: root.query
    }
    readonly property Kicker.RecentUsageModel recentModel: Kicker.RecentUsageModel { favoritesModel: root.rootModel.favoritesModel }
    readonly property Kicker.SystemModel systemModel: Kicker.SystemModel { favoritesModel: root.rootModel.systemFavoritesModel }

    function run(command) { shell.connectSource(command); }
    P5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }

    Timer { interval: 600000; running: true; repeat: true; onTriggered: root.phase = Moon.phase(new Date()) }

    Plasmoid.icon: "selenite"
    toolTipMainText: "Start"
    toolTipSubText: eclipse ? "Eclipse is on" : phaseName + ", " + lit + "% lit tonight"
    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: true

    compactRepresentation: MouseArea {
        id: button
        property bool wasOpen: false
        implicitWidth: Kirigami.Units.iconSizes.large
        Layout.minimumWidth: Math.round(height * 1.02)
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        onPressed: wasOpen = root.expanded
        onClicked: root.expanded = !wasOpen
        Accessible.name: "Start"
        Accessible.role: Accessible.Button

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: 6
            color: Kirigami.Theme.textColor
            opacity: button.pressed ? 0.16 : root.expanded ? 0.12 : button.containsMouse ? 0.09 : 0
            Behavior on opacity { NumberAnimation { duration: 90 } }
        }
        MoonGlyph {
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * 0.60)
            height: width
            phase: root.phase
            eclipse: root.eclipse
            scale: button.pressed ? 0.84 : button.containsMouse || root.expanded ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutBack; easing.overshoot: 2.6 } }
        }
    }
    fullRepresentation: Menu { app: root }

    property real openedAt: 0
    onExpandedChanged: { root.openedAt = Date.now(); if (root.expanded) root.phase = Moon.phase(new Date()); }
    Component.onCompleted: Plasmoid.activationTogglesExpanded = true
}
