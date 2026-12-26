import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import "../code/tools.js" as Tools

FocusScope {
    id: menu
    required property var app
    readonly property int gu: Kirigami.Units.gridUnit
    property string page: "home"
    readonly property bool searching: search.text.length > 0
    property var games: []

    Layout.preferredWidth: gu * 35
    Layout.preferredHeight: gu * 38
    Layout.minimumWidth: gu * 28
    Layout.minimumHeight: gu * 26
    Layout.maximumWidth: gu * 48
    focus: true

    function close() { app.expanded = false; }
    function rebuildGames() {
        // the Games category, found by icon so it works in every language
        const m = app.rootModel, out = [];
        for (let i = 0; i < m.count; i++) {
            const sub = m.modelForRow(i);
            const icon = String(m.data(m.index(i, 0), Qt.DecorationRole));
            if (sub && icon.indexOf("games") >= 0) { for (let j = 0; j < sub.count; j++) out.push({ model: sub, row: j }); }
        }
        games = out;
    }
    Connections { target: menu.app.rootModel; function onRefreshed() { menu.rebuildGames(); } }
    Connections {
        target: menu.app
        function onExpandedChanged() {
            if (menu.app.expanded) { search.forceActiveFocus(); menu.rebuildGames(); }
            else { search.text = ""; menu.page = "home"; }
        }
    }
    Component.onCompleted: { rebuildGames(); search.forceActiveFocus(); }

    // ---- right-click actions (same entries KDE's own launcher offers)
    property var actions: []
    property Item actionTile: null
    function openActions(tile, x, y) {
        const m = tile.model;
        let list = m.hasActionList ? Array.from(m.actionList ?? []) : [];
        const fav = m.favoriteId ? Tools.createFavoriteActions((t) => t.replace("Favorites", "Pinned"), app.rootModel.favoritesModel, m.favoriteId) : null;
        if (fav) list = fav.concat(list.length ? [{ type: "separator" }] : [], list);
        if (!list.length) return;
        actionTile = tile; actions = list; context.visualParent = tile; context.open(x, y);
    }
    PlasmaExtras.Menu { id: context }
    Instantiator {
        model: menu.actions
        delegate: PlasmaExtras.MenuItem {
            required property var modelData
            text: modelData.text ?? ""
            icon: modelData.icon ?? null
            separator: modelData.type === "separator"
            section: modelData.type === "title"
            enabled: modelData.type !== "title" && (modelData.enabled ?? true)
            visible: !modelData.subActions
            checkable: modelData.checkable ?? false
            checked: modelData.checked ?? false
            onClicked: if (Tools.triggerAction(menu.actionTile.source, menu.actionTile.index, modelData.actionId, modelData.actionArgument)) menu.close()
        }
        onObjectAdded: (i, o) => context.addMenuItem(o)
        onObjectRemoved: (i, o) => context.removeMenuItem(o)
    }

    ColumnLayout {
        anchors { fill: parent; margins: Math.round(menu.gu * 0.55); bottomMargin: Math.round(menu.gu * 0.2) }
        spacing: Math.round(menu.gu * 0.6)

        // ---- search and tonight's moon
        RowLayout {
            spacing: menu.gu * 0.7
            PlasmaExtras.SearchField {
                id: search
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(menu.gu * 2.1)
                placeholderText: "Search apps, files and settings"
                focus: true
                onTextChanged: { menu.app.query = text; results.currentIndex = 0; }
                Keys.onDownPressed: if (menu.searching) results.incrementCurrentIndex()
                Keys.onUpPressed: if (menu.searching) results.decrementCurrentIndex()
                Keys.onEscapePressed: menu.searching ? text = "" : menu.page === "all" ? menu.page = "home" : menu.close()
                onAccepted: if (menu.searching && results.currentItem) results.currentItem.launch()
            }
            Rectangle {
                Layout.preferredHeight: search.height
                Layout.preferredWidth: chip.implicitWidth + 22
                radius: height / 2
                color: Qt.alpha(menu.app.eclipse ? "#FF8A4C" : Kirigami.Theme.textColor, 0.07)
                RowLayout {
                    id: chip
                    anchors.centerIn: parent
                    spacing: 8
                    MoonGlyph { Layout.preferredWidth: 20; Layout.preferredHeight: 20; phase: menu.app.phase; eclipse: menu.app.eclipse }
                    PC3.Label { text: menu.app.eclipse ? "Eclipse" : menu.app.phaseName; font: Kirigami.Theme.smallFont }
                    PC3.Label { visible: !menu.app.eclipse; text: menu.app.lit + "%"; opacity: 0.6; font: Kirigami.Theme.smallFont }
                }
            }
        }

        // ---- pages
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                visible: menu.page === "home" && !menu.searching
                spacing: Math.round(menu.gu * 0.35)

                RowLayout {
                    Layout.leftMargin: 8
                    PC3.Label { text: "Pinned"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    PC3.ToolButton { text: "All apps"; icon.name: "go-next-symbolic"; LayoutMirroring.enabled: true; onClicked: menu.page = "all" }
                }
                GridView {
                    id: pinned
                    Layout.fillWidth: true
                    Layout.preferredHeight: cellHeight * 3
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    cellWidth: Math.floor(width / 6)
                    cellHeight: Math.round(menu.gu * 4.45)
                    model: menu.app.rootModel.favoritesModel
                    delegate: Tile { source: pinned.model; menu: menuRef; width: pinned.cellWidth; height: pinned.cellHeight; iconSize: Kirigami.Units.iconSizes.large - 12; rises: true }
                    PC3.ScrollBar.vertical: PC3.ScrollBar { policy: pinned.contentHeight > pinned.height + 2 ? PC3.ScrollBar.AsNeeded : PC3.ScrollBar.AlwaysOff }
                }

                // ---- play shelf
                Rectangle {
                    id: shelf
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(menu.gu * 4.7)
                    Layout.topMargin: 4
                    radius: 10
                    clip: true
                    readonly property color tint: menu.app.eclipse ? "#FF8A4C" : Kirigami.Theme.highlightColor
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.alpha(shelf.tint, menu.app.eclipse ? 0.26 : 0.17) }
                        GradientStop { position: 1; color: Qt.alpha(shelf.tint, 0.04) }
                    }
                    RowLayout {
                        anchors { fill: parent; leftMargin: 16; rightMargin: 12 }
                        spacing: 14
                        MoonGlyph { Layout.preferredWidth: menu.gu * 2.1; Layout.preferredHeight: menu.gu * 2.1; phase: menu.app.phase; eclipse: true; opacity: menu.app.eclipse ? 1 : 0.8 }
                        ColumnLayout {
                            spacing: 1
                            Layout.preferredWidth: menu.gu * 10.5
                            Layout.maximumWidth: menu.gu * 10.5
                            PC3.Label { text: "Eclipse"; font.weight: Font.DemiBold }
                            PC3.Label { text: menu.app.eclipse ? "The desktop is out of the way" : "Quiet the desktop, free the hardware"; font: Kirigami.Theme.smallFont; opacity: 0.68; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                        PC3.Switch {
                            checked: menu.app.eclipse
                            Accessible.name: "Eclipse"
                            onToggled: menu.app.run("selenite eclipse " + (checked ? "on" : "off"))
                        }
                        Item { Layout.fillWidth: true }
                        Repeater {
                            model: menu.games.slice(0, 4)
                            delegate: MouseArea {
                                id: game
                                required property var modelData
                                readonly property var idx: modelData.model.index(modelData.row, 0)
                                Layout.preferredWidth: menu.gu * 2.7
                                Layout.preferredHeight: menu.gu * 2.7
                                hoverEnabled: true
                                Accessible.name: String(modelData.model.data(idx, Qt.DisplayRole))
                                onClicked: { modelData.model.trigger(modelData.row, "", null); menu.close(); }
                                Rectangle { anchors.fill: parent; radius: 8; color: Kirigami.Theme.textColor; opacity: game.containsMouse ? 0.12 : 0.05 }
                                Kirigami.Icon { anchors.centerIn: parent; width: menu.gu * 1.8; height: width; source: game.modelData.model.data(game.idx, Qt.DecorationRole) }
                                PC3.ToolTip.text: Accessible.name
                                PC3.ToolTip.visible: containsMouse
                                PC3.ToolTip.delay: 500
                            }
                        }
                    }
                }

                PC3.Label { text: "Recent"; font.weight: Font.DemiBold; Layout.leftMargin: 8; Layout.topMargin: 8 }
                GridView {
                    id: recent
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    interactive: false
                    cellWidth: Math.floor(width / 2)
                    cellHeight: Math.round(menu.gu * 2.7)
                    model: menu.app.recentModel
                    delegate: Tile { source: recent.model; menu: menuRef; row: true; rises: true; width: recent.cellWidth; height: recent.cellHeight; detail: model.description ?? ""; visible: y + height <= recent.height + 2 }
                    PC3.Label {
                        anchors { left: parent.left; leftMargin: 8; top: parent.top; right: parent.right }
                        visible: recent.count === 0
                        text: "Apps and files you open will show up here."
                        opacity: 0.6
                        wrapMode: Text.WordWrap
                    }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                visible: menu.page === "all" && !menu.searching
                PC3.ToolButton { text: "Pinned"; icon.name: "go-previous-symbolic"; onClicked: menu.page = "home" }
                PC3.ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ListView {
                        id: all
                        clip: true
                        reuseItems: true
                        model: menu.page === "all" ? menu.app.rootModel.modelForRow(1) : null
                        section.property: "group"
                        section.criteria: ViewSection.FirstCharacter
                        section.delegate: PC3.Label { required property string section; text: section; font.weight: Font.DemiBold; color: Kirigami.Theme.highlightColor; leftPadding: 14; topPadding: 10; bottomPadding: 2 }
                        delegate: Tile { source: all.model; menu: menuRef; row: true; width: all.width - 14; height: Math.round(menu.gu * 2.2); iconSize: 26 }
                    }
                }
            }

            PC3.ScrollView {
                anchors.fill: parent
                visible: menu.searching
                ListView {
                    id: results
                    clip: true
                    model: menu.app.runnerModel.count ? menu.app.runnerModel.modelForRow(0) : null
                    section.property: "group"
                    section.delegate: PC3.Label { required property string section; text: section; font: Kirigami.Theme.smallFont; opacity: 0.65; leftPadding: 12; topPadding: 8; bottomPadding: 3 }
                    delegate: Tile { source: results.model; menu: menuRef; row: true; current: ListView.isCurrentItem; width: results.width - 14; height: Math.round(menu.gu * 2.6); detail: model.description ?? ""; iconSize: 30 }
                }
            }
            PC3.Label { anchors.centerIn: parent; visible: menu.searching && results.count === 0; text: "Nothing found for \u201c" + search.text + "\u201d"; opacity: 0.65 }
        }

        // ---- you, settings, power
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Kirigami.Theme.textColor; opacity: 0.10 }
        RowLayout {
            Layout.preferredHeight: Math.round(menu.gu * 2.5)
            spacing: 2
            KCoreAddons.KUser { id: user }
            PC3.ToolButton {
                text: user.fullName || user.loginName
                icon.name: user.faceIconUrl.toString() ? "" : "user-identity"
                icon.source: user.faceIconUrl
                icon.color: "transparent"
                onClicked: { menu.app.run("systemsettings kcm_users"); menu.close(); }
            }
            Item { Layout.fillWidth: true }
            PC3.ToolButton { icon.name: "folder-symbolic"; text: "Files"; display: PC3.AbstractButton.IconOnly; onClicked: { menu.app.run("dolphin"); menu.close(); } PC3.ToolTip.text: text; PC3.ToolTip.visible: hovered }
            PC3.ToolButton { icon.name: "configure"; text: "Settings"; display: PC3.AbstractButton.IconOnly; onClicked: { menu.app.run("systemsettings"); menu.close(); } PC3.ToolTip.text: text; PC3.ToolTip.visible: hovered }
            PC3.ToolButton { icon.name: "selenite"; icon.color: "transparent"; text: "Selenite Hub"; display: PC3.AbstractButton.IconOnly; onClicked: { menu.app.run("selenite-hub"); menu.close(); } PC3.ToolTip.text: text; PC3.ToolTip.visible: hovered }
            PC3.ToolButton {
                id: power
                icon.name: "system-shutdown-symbolic"; text: "Power"; display: PC3.AbstractButton.IconOnly
                PC3.ToolTip.text: text; PC3.ToolTip.visible: hovered
                onClicked: powerMenu.openRelative()
            }
        }
    }
    PlasmaExtras.Menu { id: powerMenu; visualParent: power; placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup }
    Instantiator {
        model: menu.app.systemModel
        delegate: PlasmaExtras.MenuItem {
            required property int index
            required property var model
            text: model.display
            icon: model.decoration
            visible: !(model.disabled ?? false)
            onClicked: { menu.app.systemModel.trigger(index, "", null); menu.close(); }
        }
        onObjectAdded: (i, o) => powerMenu.addMenuItem(o)
        onObjectRemoved: (i, o) => powerMenu.removeMenuItem(o)
    }
    readonly property Item menuRef: menu
}
