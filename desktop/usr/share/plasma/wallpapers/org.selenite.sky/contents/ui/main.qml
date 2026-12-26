/* Selenite Sky: four renders of one place, cross-faded by the clock, plus the real moon.
   SPDX-License-Identifier: GPL-2.0-or-later */
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "moon.js" as Moon

WallpaperItem {
    id: sky
    readonly property string dir: "file:///usr/share/selenite/"
    readonly property string scene: configuration.Scene || "auto"
    readonly property bool eclipse: configuration.Eclipse === true
    property real hour: 0
    property real phase: 0

    // which two renders to blend at this hour, and how far
    readonly property var keys: [[0, "night"], [5.0, "night"], [6.3, "dusk"], [7.6, "day"], [16.6, "day"], [18.2, "dusk"], [19.6, "night"], [24, "night"]]
    readonly property var blend: {
        if (scene !== "auto") return { a: scene, b: scene, t: 0 };
        for (let i = 1; i < keys.length; i++) {
            if (hour <= keys[i][0]) { const t = (hour - keys[i - 1][0]) / (keys[i][0] - keys[i - 1][0]); return { a: keys[i - 1][1], b: keys[i][1], t: t * t * (3 - 2 * t) }; }
        }
        return { a: "night", b: "night", t: 0 };
    }
    readonly property real daylight: (blend.a === "day" ? 1 - blend.t : 0) + (blend.b === "day" ? blend.t : 0)

    function tick() { const d = new Date(); hour = d.getHours() + d.getMinutes() / 60; phase = Moon.phase(d); }
    Component.onCompleted: tick()
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: sky.tick() }

    component Layer: Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize: Qt.size(Math.ceil(sky.width * Screen.devicePixelRatio), 0)
        visible: opacity > 0
    }
    Rectangle { anchors.fill: parent; color: "#0B1115" }
    Layer { source: sky.dir + "scenes/" + sky.blend.a + ".jpg"; retainWhileLoading: true }
    Layer { source: sky.blend.b !== sky.blend.a ? sky.dir + "scenes/" + sky.blend.b + ".jpg" : ""; opacity: sky.blend.t }
    Layer {
        id: dark
        source: sky.eclipse || opacity > 0 ? sky.dir + "scenes/eclipse.jpg" : ""
        opacity: sky.eclipse && status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 1400; easing.type: Easing.InOutQuad } }
    }

    // now and then a shooting star, at night only. Nothing is drawn between two of them.
    Item {
        id: star
        readonly property bool wanted: sky.daylight < 0.15 && !sky.eclipse && configuration.ShowStars !== false && Kirigami.Units.longDuration > 1
        property real t: 0
        property real fromX: 0; property real fromY: 0; property real reach: 0; property real tilt: 0
        visible: t > 0 && t < 1
        function fall() {
            fromX = sky.width * (0.30 + Math.random() * 0.55); fromY = sky.height * (0.04 + Math.random() * 0.16);
            reach = sky.width * (0.22 + Math.random() * 0.12); tilt = 152 + Math.random() * 14; go.restart();
        }
        Timer { id: wait; interval: 25000 + Math.random() * 50000; running: star.wanted; repeat: true; onTriggered: { star.fall(); interval = 25000 + Math.random() * 50000; } }
        NumberAnimation { id: go; target: star; property: "t"; from: 0; to: 1; duration: 850; easing.type: Easing.OutQuad }
        Rectangle {
            width: star.reach * 0.7 * Math.sin(Math.PI * Math.min(1, star.t * 1.1)); height: Math.max(2, sky.height / 430); radius: height / 2; antialiasing: true
            x: star.fromX + Math.cos(star.tilt * Math.PI / 180) * star.reach * star.t - width; y: star.fromY + Math.sin(star.tilt * Math.PI / 180) * star.reach * star.t
            transformOrigin: Item.Right; rotation: star.tilt
            opacity: Math.min(1, 1.5 * Math.sin(Math.PI * star.t))
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#00DFF7EE" } GradientStop { position: 0.75; color: "#C8DFF7EE" } GradientStop { position: 1; color: "#FFFFFF" } }
        }
    }

    // the moon crosses the empty part of the sky between dusk and dawn
    Item {
        id: moon
        visible: configuration.ShowMoon !== false
        readonly property real night: ((sky.hour + 6) % 24) / 12          // 0 at 18:00, 1 at 06:00
        readonly property real u: Math.max(0, Math.min(1, night > 1 ? 0.5 : night))
        readonly property real k: Math.max(sky.width / 3840, sky.height / 2160)
        width: 370 * k
        height: width
        x: sky.width * (0.17 + 0.27 * u) - width / 2
        y: sky.height * (0.31 - 0.13 * Math.sin(Math.PI * Math.min(1, 0.25 + u * 0.6))) - height / 2
        Image {
            anchors.centerIn: parent
            width: parent.width * 4.6; height: width
            source: sky.dir + "scenes/halo-night.png"
            opacity: 0.36 * Moon.illumination(sky.phase) * (1 - sky.daylight) * (1 - dark.opacity)
        }
        Image {
            anchors.centerIn: parent
            width: parent.width * 4.6; height: width
            source: dark.visible ? sky.dir + "scenes/halo-eclipse.png" : ""
            opacity: 0.5 * dark.opacity
        }
        Image {
            anchors.fill: parent
            source: sky.dir + "moon/phase-" + ("0" + Moon.frame(sky.phase)).slice(-2) + ".png"
            smooth: true; mipmap: true
            opacity: (1 - 0.45 * sky.daylight) * (1 - dark.opacity)
        }
        Image { anchors.fill: parent; source: dark.visible ? sky.dir + "moon/eclipse.png" : ""; smooth: true; mipmap: true; opacity: dark.opacity }
    }
}
