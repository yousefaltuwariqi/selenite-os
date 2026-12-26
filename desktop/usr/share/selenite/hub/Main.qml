import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "moon.js" as Moon

QQC2.ApplicationWindow {
    id: win
    width: 1060; height: 720; minimumWidth: 860; minimumHeight: 580
    visible: true
    title: "Selenite Hub"
    color: Kirigami.Theme.backgroundColor
    readonly property var info: hub.info
    readonly property real phase: Moon.phase(new Date())
    readonly property color fg: Kirigami.Theme.textColor
    readonly property color hi: Kirigami.Theme.highlightColor
    property string page: startPage
    property var jobs: ({})
    readonly property int quick: Kirigami.Units.longDuration   // follows the speed set for the whole desktop
    readonly property var pages: [["welcome", "Welcome", "selenite"], ["look", "Look", "selenite-look"], ["play", "Play", "selenite-play"], ["windows", "Coming from Windows", "selenite-run"], ["rewind", "Rewind", "selenite-rewind"], ["about", "About", "selenite-about"]]
    Connections { target: hub; function onJob(k, text, busy) { const j = Object.assign({}, win.jobs); j[k] = { text: text, busy: busy }; win.jobs = j; } }

    component H1: QQC2.Label { font.pointSize: 21; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.WordWrap }
    component H2: QQC2.Label { font.pointSize: 12; font.weight: Font.DemiBold; Layout.fillWidth: true; Layout.topMargin: 14 }
    component Body: QQC2.Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.78; lineHeight: 1.15 }
    component Card: Rectangle { radius: 12; color: Qt.alpha(win.fg, 0.045); border { width: 1; color: Qt.alpha(win.fg, 0.08) } }
    component Page: QQC2.ScrollView {
        id: pg
        // a page glides up into place when you turn to it
        property real rise: 0
        opacity: 1 - rise; transform: Translate { y: 28 * pg.rise }
        onVisibleChanged: if (visible) enter.restart()
        NumberAnimation { id: enter; target: pg; property: "rise"; from: 1; to: 0; duration: win.quick * 1.5; easing.type: Easing.OutCubic }
        default property alias content: col.data
        contentWidth: availableWidth
        ColumnLayout { id: col; x: 36; width: pg.availableWidth - 72; spacing: 10; Item { Layout.preferredHeight: 18 } }
    }
    component Choice: QQC2.AbstractButton {
        id: ch
        property bool on: false
        property string image: ""
        Layout.fillWidth: true; Layout.preferredWidth: 1   // equal shares, whatever size the pictures are
        Accessible.checked: on
        contentItem: ColumnLayout {
            spacing: 8
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: width * 0.52; radius: 10; color: Qt.alpha(win.fg, 0.06); clip: true
                scale: ch.down ? 0.97 : ch.hovered ? 1.025 : 1
                Behavior on scale { NumberAnimation { duration: win.quick; easing.type: Easing.OutBack } }
                Image { anchors { fill: parent; margins: 3 } source: ch.image; fillMode: Image.PreserveAspectCrop; sourceSize.width: 520; asynchronous: true }
                Rectangle { anchors.fill: parent; radius: 10; color: "transparent"; border { width: ch.on ? 3 : ch.hovered ? 2 : 1; color: ch.on ? win.hi : Qt.alpha(win.fg, ch.hovered ? 0.4 : 0.15) } }
            }
            QQC2.Label { text: ch.text; font.weight: ch.on ? Font.DemiBold : Font.Normal; Layout.alignment: Qt.AlignHCenter }
        }
        background: null
    }

    // asked before going back, and again once it is done
    component Ask: QQC2.Dialog {
        id: ask
        property alias body: words.text
        property string yes: ""
        property string no: "Cancel"
        signal agreed()
        parent: QQC2.Overlay.overlay; anchors.centerIn: parent; width: 460; modal: true; padding: 24
        background: Rectangle { radius: 12; color: win.color; border.width: 1; border.color: Qt.alpha(win.fg, 0.16) }
        header: null; footer: null
        contentItem: ColumnLayout {
            spacing: 10
            QQC2.Label { text: ask.title; font.pointSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.WordWrap }
            QQC2.Label { id: words; Layout.fillWidth: true; wrapMode: Text.WordWrap; opacity: 0.8; lineHeight: 1.15 }
            RowLayout {
                Layout.alignment: Qt.AlignRight; Layout.topMargin: 10; spacing: 8
                QQC2.Button { text: ask.no; onClicked: ask.close() }
                QQC2.Button { text: ask.yes; highlighted: true; focus: true; onClicked: { ask.close(); ask.agreed(); } }
            }
        }
    }
    Ask {
        id: confirm
        property int n: 0
        title: "Go back to restore point " + n + "?"
        body: "The system, its settings and installed programs return to how they were then. Your files in Home stay as they are. What you have now is kept, so this can be undone too."
        yes: "Go back"
        onAgreed: hub.goBack(n)
    }
    Ask {
        id: rewound
        title: "Ready. Restart to finish."
        body: "Changes you make to the system before restarting won\u2019t be there afterwards."
        yes: "Restart now"; no: "Later"
        onAgreed: hub.launch("busctl --user call org.kde.Shutdown /Shutdown org.kde.Shutdown logoutAndReboot")
    }
    Connections { target: hub; function onRewound(n) { rewound.open(); } }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.fillHeight: true; Layout.preferredWidth: 226
            color: Qt.alpha(win.fg, 0.035)
            ColumnLayout {
                anchors { fill: parent; margins: 12 }
                spacing: 3
                Repeater {
                    model: win.pages
                    delegate: QQC2.AbstractButton {
                        id: nav
                        required property var modelData
                        readonly property bool on: win.page === modelData[0]
                        Layout.fillWidth: true; implicitHeight: 42
                        text: modelData[1]
                        onClicked: win.page = modelData[0]
                        background: Rectangle { radius: 8; color: nav.on ? Qt.alpha(win.hi, 0.17) : Qt.alpha(win.fg, nav.hovered ? 0.07 : 0)
                            Behavior on color { ColorAnimation { duration: win.quick / 2 } }
                            Rectangle { visible: height > 1; width: 3; height: nav.on ? 18 : 0; radius: 2; Behavior on height { NumberAnimation { duration: win.quick; easing.type: Easing.OutBack } } color: win.hi; anchors { left: parent.left; verticalCenter: parent.verticalCenter } } }
                        contentItem: RowLayout { spacing: 11; Item { Layout.preferredWidth: 1 } Kirigami.Icon { source: nav.modelData[2]; Layout.preferredWidth: 20; Layout.preferredHeight: 20 } QQC2.Label { text: nav.text; Layout.fillWidth: true; font.weight: nav.on ? Font.DemiBold : Font.Normal; elide: Text.ElideRight } }
                    }
                }
                Item { Layout.fillHeight: true }
                RowLayout {
                    spacing: 10; Layout.leftMargin: 10; Layout.bottomMargin: 6
                    MoonGlyph { Layout.preferredWidth: 26; Layout.preferredHeight: 26; phase: win.phase; eclipse: win.info.eclipse === true }
                    ColumnLayout { spacing: 0
                        QQC2.Label { text: win.info.eclipse ? "Eclipse is on" : Moon.name(win.phase); font: Kirigami.Theme.smallFont }
                        QQC2.Label { text: win.info.eclipse ? "" : Math.round(Moon.illumination(win.phase) * 100) + "% lit tonight"; visible: text; font: Kirigami.Theme.smallFont; opacity: 0.6 }
                    }
                }
            }
        }

        StackLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            currentIndex: Math.max(0, win.pages.findIndex(p => p[0] === win.page))

            // ------------------------------------------------ welcome
            ColumnLayout {
                spacing: 0
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: win.height * 0.42
                    clip: true
                    Image { anchors.fill: parent; source: "file:///usr/share/selenite/scenes/" + (win.info.eclipse ? "eclipse" : win.info.scheme === "SeleniteDay" ? "day" : "night") + ".jpg"; fillMode: Image.PreserveAspectCrop; sourceSize.width: 1400; verticalAlignment: Image.AlignVCenter; asynchronous: true }
                    Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#B80B1115" } GradientStop { position: 0.62; color: "#000B1115" } } }
                    ColumnLayout {
                        anchors { left: parent.left; leftMargin: 36; verticalCenter: parent.verticalCenter }
                        width: parent.width * 0.55; spacing: 8
                        QQC2.Label { text: { const h = new Date().getHours(); return (h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening") + (win.info.live ? "" : ", " + win.info.user); } color: "#F4F8F6"; font.pointSize: 25; font.weight: Font.DemiBold; Layout.fillWidth: true; wrapMode: Text.WordWrap }
                        QQC2.Label { text: win.info.live ? "You\u2019re trying Selenite from the USB stick. Nothing on this PC has changed." : "This is Selenite. It works the way your hands already know, with a few things of its own."; color: "#D5E2E0"; Layout.fillWidth: true; wrapMode: Text.WordWrap; lineHeight: 1.15 }
                        QQC2.AbstractButton {
                            id: go
                            visible: win.info.live === true; Layout.topMargin: 10; implicitWidth: goText.implicitWidth + 40; implicitHeight: 42
                            Accessible.name: "Install Selenite"; hoverEnabled: true
                            background: Rectangle { radius: 8; color: go.down ? "#7FD0AC" : go.hovered ? "#B6F2D6" : "#9FE8C5"; border.width: go.visualFocus ? 2 : 0; border.color: "#F4F8F6" }
                            contentItem: QQC2.Label { id: goText; text: "Install Selenite"; color: "#0B1F17"; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                            onClicked: hub.launch("/usr/local/bin/selenite-install")
                        }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 28
                    columns: 2; columnSpacing: 14; rowSpacing: 14; uniformCellWidths: true
                    component Go: QQC2.AbstractButton {
                        id: go
                        property string about; property string ic
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.maximumHeight: 150
                        scale: go.down ? 0.98 : go.hovered ? 1.015 : 1
                        Behavior on scale { NumberAnimation { duration: win.quick; easing.type: Easing.OutBack } }
                        background: Card { color: Qt.alpha(win.fg, go.down ? 0.12 : go.hovered ? 0.085 : 0.045) }
                        contentItem: RowLayout { spacing: 16; Item { Layout.preferredWidth: 4 }
                            Kirigami.Icon { source: go.ic; Layout.preferredWidth: 42; Layout.preferredHeight: 42 }
                            ColumnLayout { spacing: 3; QQC2.Label { text: go.text; font.weight: Font.DemiBold; font.pointSize: 11 } Body { text: go.about; maximumLineCount: 3; elide: Text.ElideRight } } Item { Layout.preferredWidth: 6 } }
                    }
                    Go { text: "Make it yours"; about: "Night, day or both. Taskbar in the middle or on the left."; ic: "selenite-look"; onClicked: win.page = "look" }
                    Go { text: "Get your games"; about: "Steam is here. Add Epic, GOG and the rest in a click."; ic: "selenite-play"; onClicked: win.page = "play" }
                    Go { text: "Coming from Windows?"; about: "Where everything went, and what your .exe files do now."; ic: "selenite-run"; onClicked: win.page = "windows" }
                    Go { text: win.info.live ? "What\u2019s inside" : "Undo anything"; about: win.info.live ? "The kernel, graphics driver and desktop this stick is running." : "Every update makes a restore point. Go back if one goes wrong."; ic: win.info.live ? "selenite-about" : "selenite-rewind"; onClicked: win.page = win.info.live ? "about" : "rewind" }
                }
            }

            // ------------------------------------------------ look
            Page {
                H1 { text: "Look" }
                H2 { text: "Theme" }
                RowLayout {
                    spacing: 16
                    Choice { text: "Night"; image: "file:///usr/share/selenite/scenes/night.jpg"; on: !win.info.auto && win.info.scheme !== "SeleniteDay"; onClicked: hub.selenite("look night") }
                    Choice { text: "Day"; image: "file:///usr/share/selenite/scenes/day.jpg"; on: !win.info.auto && win.info.scheme === "SeleniteDay"; onClicked: hub.selenite("look day") }
                    Choice { text: "Follow the sun"; image: "file:///usr/share/selenite/scenes/dusk.jpg"; on: win.info.auto === true; onClicked: hub.selenite("look auto") }
                }
                H2 { text: "Taskbar" }
                RowLayout {
                    spacing: 10
                    QQC2.RadioButton { text: "Icons in the centre"; checked: win.info.taskbar !== "left"; onClicked: hub.selenite("taskbar center") }
                    QQC2.RadioButton { text: "Icons on the left"; checked: win.info.taskbar === "left"; onClicked: hub.selenite("taskbar left") }
                }
                H2 { text: "Motion" }
                RowLayout {
                    spacing: 10
                    QQC2.RadioButton { text: "Calm"; checked: win.info.motion === "calm"; onClicked: hub.selenite("motion calm") }
                    QQC2.RadioButton { text: "Quick"; checked: win.info.motion === "quick"; onClicked: hub.selenite("motion quick") }
                    QQC2.RadioButton { text: "Wild"; checked: win.info.motion === "wild"; onClicked: hub.selenite("motion wild") }
                }
                Body { text: "Quick: windows spring open and pour into the taskbar. Wild: they also bend while you drag them, and shatter when you close them." }
                H2 { text: "Accent colour" }
                RowLayout {
                    spacing: 10
                    Repeater {
                        model: [["default", "Lume"], ["#7CC4F2", "Sky"], ["#F2B866", "Amber"], ["#FF9A7A", "Coral"], ["#E79AC0", "Rose"], ["#B9A8F0", "Lilac"], ["#C9D3D3", "Pearl"]]
                        delegate: QQC2.AbstractButton {
                            id: sw
                            required property var modelData
                            implicitWidth: 40; implicitHeight: 40
                            Accessible.name: modelData[1]
                            QQC2.ToolTip.text: modelData[1]; QQC2.ToolTip.visible: hovered
                            onClicked: hub.selenite("accent " + modelData[0])
                            scale: sw.down ? 0.92 : sw.hovered ? 1.12 : 1
                            Behavior on scale { NumberAnimation { duration: win.quick; easing.type: Easing.OutBack } }
                            background: Rectangle { radius: 20; color: sw.modelData[0] === "default" ? (win.info.scheme === "SeleniteDay" ? "#14805F" : "#9FE8C5") : sw.modelData[0]; border { width: sw.hovered ? 3 : 0; color: win.fg } }
                        }
                    }
                }
                H2 { text: "Wallpaper" }
                Body { text: "Selenite Sky moves from day to dusk to night with your clock, and shows the moon in its real phase. You can also hold it at one time." }
                RowLayout { spacing: 8; Repeater { model: [["auto", "Follow the clock"], ["day", "Day"], ["dusk", "Dusk"], ["night", "Night"]]; delegate: QQC2.Button { required property var modelData; text: modelData[1]; onClicked: hub.selenite("sky " + modelData[0]) } } }
                Item { Layout.preferredHeight: 24 }
            }

            // ------------------------------------------------ play
            Page {
                H1 { text: "Play" }
                Card {
                    Layout.fillWidth: true; Layout.preferredHeight: ecl.implicitHeight + 40
                    color: Qt.alpha("#FF8A4C", win.info.eclipse ? 0.20 : 0.10); border.color: Qt.alpha("#FF8A4C", 0.35)
                    RowLayout {
                        id: ecl
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 22 }
                        spacing: 20
                        MoonGlyph { Layout.preferredWidth: 62; Layout.preferredHeight: 62; eclipse: true }
                        ColumnLayout {
                            spacing: 4
                            QQC2.Label { text: "Eclipse"; font.pointSize: 14; font.weight: Font.DemiBold }
                            Body { text: "Turns off notifications, blur and file indexing, and switches your PC to its performance profile. Everything goes back the way it was when you leave. Press Win+G to switch." }
                        }
                        QQC2.Switch { checked: win.info.eclipse === true; Accessible.name: "Eclipse"; onToggled: hub.selenite("eclipse " + (checked ? "on" : "off")) }
                    }
                }
                H2 { text: "Graphics card for games"; visible: hub.gpu.cards.length > 1 || hub.gpu.waiting.length > 0 }
                Repeater {
                    model: hub.gpu.waiting
                    delegate: Card {
                        id: dock
                        required property string modelData
                        Layout.fillWidth: true; Layout.preferredHeight: dockRow.implicitHeight + 28
                        RowLayout {
                            id: dockRow
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 16 }
                            spacing: 14
                            Body { text: dock.modelData + " is connected but not approved yet, so a graphics card in it can't be used." }
                            QQC2.Button { text: "Approve\u2026"; onClicked: hub.launch("systemsettings kcm_bolt") }
                        }
                    }
                }
                Card {
                    visible: hub.gpu.cards.length > 1
                    Layout.fillWidth: true; Layout.preferredHeight: gpuCol.implicitHeight + 28
                    ColumnLayout {
                        id: gpuCol
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 16 }
                        spacing: 6
                        QQC2.RadioButton { text: "Always the better card (Selenite picks it)"; checked: !hub.gpu.chosen; onClicked: hub.useGpu(0) }
                        Repeater {
                            model: hub.gpu.cards
                            delegate: RowLayout {
                                id: gpuRow
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true; spacing: 10
                                QQC2.RadioButton { text: gpuRow.modelData.name; enabled: gpuRow.modelData.driver !== ""; checked: hub.gpu.chosen && hub.gpu.using === gpuRow.index; onClicked: hub.useGpu(gpuRow.index + 1) }
                                QQC2.Label { text: gpuRow.modelData.where + (gpuRow.modelData.driver === "" ? ", no driver" : ""); opacity: 0.65; font: Kirigami.Theme.smallFont }
                                QQC2.Label { visible: hub.gpu.using === gpuRow.index; text: "In use for games"; color: Kirigami.Theme.positiveTextColor; font: Kirigami.Theme.smallFont }
                                Item { Layout.fillWidth: true }
                            }
                        }
                        Body { text: "Used by Steam, Heroic, Lutris, RetroArch and .exe files. Close and reopen them after changing it. Close your games before unplugging an external card." }
                    }
                }
                H2 { text: "Launchers and extras" }
                GridLayout {
                    columns: 2; columnSpacing: 12; rowSpacing: 12; uniformCellWidths: true; Layout.fillWidth: true
                    Repeater {
                        model: hub.apps
                        delegate: Card {
                            id: appCard
                            required property var modelData
                            readonly property var j: win.jobs[modelData.id] ?? ({ text: "", busy: false })
                            Layout.fillWidth: true; Layout.preferredHeight: 82
                            RowLayout {
                                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                                spacing: 13
                                Kirigami.Icon { source: appCard.modelData.icon; fallback: "applications-games"; Layout.preferredWidth: 38; Layout.preferredHeight: 38 }
                                ColumnLayout { spacing: 1
                                    QQC2.Label { text: appCard.modelData.name; font.weight: Font.DemiBold }
                                    QQC2.Label { text: appCard.j.text || appCard.modelData.about; Layout.fillWidth: true; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; opacity: 0.7; font: Kirigami.Theme.smallFont }
                                }
                                QQC2.BusyIndicator { visible: appCard.j.busy; Layout.preferredWidth: 28; Layout.preferredHeight: 28 }
                                QQC2.Button { visible: !appCard.j.busy; text: appCard.modelData.installed ? "Open" : "Install"; onClicked: appCard.modelData.installed ? hub.open(appCard.modelData.id) : hub.install(appCard.modelData.id) }
                            }
                        }
                    }
                }
                H2 { text: "Getting more from Steam" }
                Body { text: "To run Windows games, open Steam > Settings > Compatibility and turn on Steam Play for all titles. To add GameMode and the frame counter to a game, paste this into its launch options:" }
                RowLayout {
                    QQC2.TextField { id: opt; readOnly: true; text: "selenite-play %command%"; font.family: "JetBrains Mono"; Layout.preferredWidth: 300 }
                    QQC2.Button { text: "Copy"; icon.name: "edit-copy"; onClicked: { opt.selectAll(); opt.copy(); opt.deselect(); } }
                }
                Body { text: "Want the whole screen? Choose \u201cEclipse (Steam full screen)\u201d at the bottom of the sign-in screen for a console-style session with no desktop at all." }
                Item { Layout.preferredHeight: 24 }
            }

            // ------------------------------------------------ windows
            Page {
                H1 { text: "Coming from Windows" }
                Body { text: "Most shortcuts you know still work: Win opens Start, Win+E opens files, Win+L locks, Win+V shows the clipboard, Win+Shift+S takes a screenshot and Alt+Tab switches windows." }
                H2 { text: "Where did it go?" }
                Card {
                    Layout.fillWidth: true; Layout.preferredHeight: map.implicitHeight + 16
                    ColumnLayout {
                        id: map
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
                        spacing: 0
                        Repeater {
                            model: [["File Explorer", "Dolphin", "Win+E", "dolphin", "system-file-manager"], ["Settings and Control Panel", "System Settings", "Win+I", "systemsettings", "systemsettings"], ["Task Manager", "System Monitor", "Ctrl+Shift+Esc", "plasma-systemmonitor", "utilities-system-monitor"], ["Microsoft Store", "Discover", "", "plasma-discover", "plasmadiscover"], ["Snipping Tool", "Spectacle", "Win+Shift+S", "spectacle", "spectacle"], ["Notepad", "Kate", "", "kate", "kate"], ["Photos", "Gwenview", "", "gwenview", "gwenview"], ["Terminal and PowerShell", "Konsole", "Ctrl+Alt+T", "konsole", "utilities-terminal"], ["Disk Management", "Partition Manager", "", "partitionmanager", "partitionmanager"], ["System Restore", "Rewind", "", "", "selenite-rewind"], ["Phone Link", "KDE Connect", "", "kdeconnect-app", "kdeconnect"]]
                            delegate: RowLayout {
                                id: r
                                required property var modelData
                                Layout.fillWidth: true; Layout.preferredHeight: 44; Layout.leftMargin: 12; Layout.rightMargin: 6; spacing: 12
                                QQC2.Label { text: r.modelData[0]; Layout.preferredWidth: 220; opacity: 0.72 }
                                Kirigami.Icon { source: r.modelData[4]; Layout.preferredWidth: 24; Layout.preferredHeight: 24 }
                                QQC2.Label { text: r.modelData[1]; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                QQC2.Label { text: r.modelData[2]; opacity: 0.6; font: Kirigami.Theme.smallFont }
                                QQC2.ToolButton { text: "Open"; onClicked: r.modelData[3] ? hub.launch(r.modelData[3]) : win.page = "rewind" }
                            }
                        }
                    }
                }
                H2 { text: "Your .exe files" }
                Body { text: "Double-click one and Selenite asks before running it with Proton, the same technology the Steam Deck uses. Many programs and most games work. For everyday apps, look in Discover first: a Linux version usually runs better." }
                H2 { text: "What won\u2019t work" }
                Body { text: "Some online games block Linux through their anti-cheat, including Valorant and Fortnite. Microsoft Office and Adobe apps don\u2019t install either. Their web versions do work, and LibreOffice is in Discover." }
                Item { Layout.preferredHeight: 24 }
            }

            // ------------------------------------------------ rewind
            Page {
                H1 { text: "Rewind" }
                Body { text: "A restore point is saved before and after every system update. If something breaks, pick one and restart. Your files in Home aren\u2019t touched. You can also start an older restore point from the boot menu." }
                RowLayout {
                    visible: hub.canRewind
                    Layout.topMargin: 6
                    QQC2.TextField { id: note; placeholderText: "What are you about to do?"; Layout.preferredWidth: 320; onAccepted: make.clicked() }
                    QQC2.Button { id: make; text: "Save restore point"; icon.name: "document-save"; enabled: !(win.jobs.rewind?.busy ?? false); onClicked: { hub.makePoint(note.text); note.clear(); } }
                }
                Body { visible: text; text: win.jobs.rewind?.text ?? ""; color: win.hi; opacity: 1 }
                Card { visible: !hub.canRewind; Layout.fillWidth: true; Layout.preferredHeight: 92; Body { anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 22 } text: win.info.live ? "Restore points start once Selenite is installed. They need the installer\u2019s default Btrfs disk layout." : "Restore points aren\u2019t available, because this system isn\u2019t on the installer\u2019s default Btrfs disk layout." } }
                QQC2.Label { visible: hub.canRewind && hub.snaps.length === 0; text: "No restore points yet."; opacity: 0.6 }
                Repeater {
                    model: hub.snaps
                    delegate: Card {
                        id: sn
                        required property var modelData
                        Layout.fillWidth: true; Layout.preferredHeight: 62
                        RowLayout {
                            anchors { fill: parent; leftMargin: 18; rightMargin: 12 }
                            spacing: 16
                            QQC2.Label { text: sn.modelData.number; font.weight: Font.DemiBold; color: win.hi; Layout.preferredWidth: 34 }
                            ColumnLayout { spacing: 0; QQC2.Label { text: sn.modelData.note || "Restore point"; Layout.fillWidth: true; elide: Text.ElideRight } QQC2.Label { text: sn.modelData.date; opacity: 0.6; font: Kirigami.Theme.smallFont } }
                            QQC2.Button { text: "Go back"; onClicked: { confirm.n = sn.modelData.number; confirm.open(); } }
                        }
                    }
                }
                Item { Layout.preferredHeight: 24 }
            }

            // ------------------------------------------------ about
            Page {
                RowLayout { spacing: 22
                    Image { source: "file:///usr/share/selenite/logo.svg"; sourceSize: Qt.size(112, 112) }
                    ColumnLayout { H1 { text: win.info.name ?? "Selenite OS" } Body { text: "Selenite is a mineral clear enough that the Romans cut it into window panes. It is named after the moon." } }
                }
                H2 { text: "This PC" }
                GridLayout {
                    columns: 2; columnSpacing: 26; rowSpacing: 7
                    Repeater {
                        model: ["Desktop", "KDE Plasma " + (win.info.plasma ?? ""), "Kernel", "Linux " + (win.info.kernel ?? ""), "Graphics", (win.info.gpu ?? []).join("\n"), "Memory", win.info.memory ?? ""]
                        delegate: QQC2.Label { required property string modelData; required property int index; text: modelData; opacity: index % 2 ? 1 : 0.6; Layout.alignment: Qt.AlignTop }
                    }
                }
                RowLayout { visible: !win.info.live; Layout.topMargin: 12; QQC2.Button { text: "Check for updates"; icon.name: "system-software-update"; onClicked: hub.launch("konsole --hold -e selenite update") } }
                H2 { text: "Something not right?" }
                Body { text: win.info.live ? "While you run from the stick, error messages are copied to its \u201cselenite-logs\u201d folder by themselves. No names, addresses or accounts." : "This saves the error messages of the desktop, the graphics cards and Steam in a folder you can pass on. No names, addresses or accounts." }
                QQC2.Button { text: "Save a report"; icon.name: "document-save"; enabled: !(win.jobs.report && win.jobs.report.busy); onClicked: hub.report() }
                H2 { text: "Credits" }
                Body { text: "Built on Arch Linux and KDE Plasma. Moon imagery from NASA\u2019s Scientific Visualization Studio. App icons by Papirus. Typeface: Figtree, by Erik Kennedy." }
                Item { Layout.preferredHeight: 24 }
            }
        }
    }
}
