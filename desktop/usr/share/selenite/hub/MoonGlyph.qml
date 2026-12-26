import QtQuick
import org.kde.kirigami as Kirigami

// A crisp vector moon at any size. In Eclipse it becomes a corona.
Item {
    id: glyph
    property real phase: 0.5
    property bool eclipse: false
    property color lit: Kirigami.Theme.textColor
    property color ember: "#FF8A4C"
    // on a light panel the moon keeps its own patch of night sky, or it would read as a new moon
    readonly property bool onLight: lit.hslLightness < 0.5
    property real corona: eclipse ? 1 : 0
    Behavior on corona { NumberAnimation { duration: 700; easing.type: Easing.InOutCubic } }
    onPhaseChanged: canvas.requestPaint()
    onCoronaChanged: canvas.requestPaint()
    onLitChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const s = Math.min(width, height), cx = width / 2, cy = height / 2, r = s / 2 - Math.max(1, s * 0.045);
            const day = glyph.onLight, l = day ? Qt.rgba(0.965, 0.98, 0.975, 1) : glyph.lit, a = 1 - glyph.corona;
            // unlit disc and its rim, so a new moon is still a button
            c.beginPath(); c.arc(cx, cy, r, 0, 2 * Math.PI);
            c.fillStyle = day ? Qt.rgba(0.17, 0.27, 0.30, a) : Qt.rgba(l.r, l.g, l.b, 0.13 * a); c.fill();
            c.lineWidth = Math.max(1, s * 0.035); c.strokeStyle = day ? Qt.rgba(0.17, 0.27, 0.30, a) : Qt.rgba(l.r, l.g, l.b, 0.42 * a); c.stroke();
            if (a > 0) {
                const p = glyph.phase, k = Math.cos(2 * Math.PI * p), d = p <= 0.5 ? 1 : -1, n = 48;
                c.beginPath();
                for (let i = 0; i <= n; i++) { const t = -Math.PI / 2 + Math.PI * i / n; c.lineTo(cx + d * r * Math.cos(t), cy + r * Math.sin(t)); }
                for (let i = n; i >= 0; i--) { const t = -Math.PI / 2 + Math.PI * i / n; c.lineTo(cx + d * k * r * Math.cos(t), cy + r * Math.sin(t)); }
                c.closePath(); c.fillStyle = Qt.rgba(l.r, l.g, l.b, a); c.fill();
                // three soft seas keep it from reading as a plain circle
                if (s >= 20) {
                    c.save(); c.clip();
                    c.fillStyle = Qt.rgba(0, 0, 0, 0.13 * a);
                    for (const m of [[-0.30, -0.28, 0.27], [0.24, -0.22, 0.22], [-0.38, 0.16, 0.20], [0.40, 0.10, 0.15]]) { c.beginPath(); c.arc(cx + m[0] * r, cy + m[1] * r, m[2] * r, 0, 2 * Math.PI); c.fill(); }
                    c.restore();
                }
            }
            if (glyph.corona > 0) {
                const e = glyph.ember, o = glyph.corona;
                c.beginPath(); c.arc(cx, cy, r * 0.80, 0, 2 * Math.PI); c.fillStyle = Qt.rgba(0.05, 0.03, 0.02, o); c.fill();
                c.lineWidth = r * 0.40; c.strokeStyle = Qt.rgba(e.r, e.g, e.b, 0.28 * o); c.beginPath(); c.arc(cx, cy, r * 0.84, 0, 2 * Math.PI); c.stroke();
                c.lineWidth = Math.max(1.5, r * 0.17); c.strokeStyle = Qt.rgba(e.r, e.g, e.b, o); c.beginPath(); c.arc(cx, cy, r * 0.76, 0, 2 * Math.PI); c.stroke();
                c.beginPath(); c.arc(cx + r * 0.54, cy - r * 0.54, r * 0.17, 0, 2 * Math.PI); c.fillStyle = Qt.rgba(1, 0.90, 0.82, o); c.fill();
            }
        }
    }
}
