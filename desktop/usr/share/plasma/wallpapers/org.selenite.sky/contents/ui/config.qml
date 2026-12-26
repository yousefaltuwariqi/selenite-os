import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: root
    twinFormLayouts: parentLayout
    property alias formLayout: root
    property string cfg_Scene
    property alias cfg_ShowMoon: moon.checked
    readonly property var scenes: ["auto", "day", "dusk", "night"]
    QQC2.ComboBox {
        Kirigami.FormData.label: "Scene:"
        model: ["Follow the time of day", "Always day", "Always dusk", "Always night"]
        currentIndex: Math.max(0, root.scenes.indexOf(root.cfg_Scene))
        onActivated: root.cfg_Scene = root.scenes[currentIndex]
    }
    QQC2.CheckBox { id: moon; text: "Show the moon in its current phase" }
}
