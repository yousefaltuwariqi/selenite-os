import QtQuick
import calamares.slideshow 1.0

Presentation {
    id: show
    function onActivate() { timer.running = true; }
    function onLeave() { timer.running = false; }
    Timer { id: timer; interval: 9000; repeat: true; onTriggered: show.goToNextSlide() }
    component Scene: Slide {
        id: sc
        property string image; property string head; property string body
        anchors.fill: parent
        Image { anchors.fill: parent; source: "file:///usr/share/wallpapers/" + sc.image + "/contents/images/3840x2160.jpg"; fillMode: Image.PreserveAspectCrop; sourceSize.width: 1300; asynchronous: true }
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: parent.height * 0.5; gradient: Gradient { GradientStop { position: 0; color: "#000B1115" } GradientStop { position: 1; color: "#E60B1115" } } }
        Column {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 34 }
            spacing: 6
            Text { text: sc.head; color: "#F4F8F6"; font { family: "Figtree"; pixelSize: 27; weight: Font.DemiBold } }
            Text { text: sc.body; color: "#D5E2E0"; width: parent.width * 0.72; wrapMode: Text.WordWrap; lineHeight: 1.2; font { family: "Figtree"; pixelSize: 16 } }
        }
    }
    Scene { image: "SeleniteNight"; head: "Your moon is the real one"; body: "The Start button and the wallpaper show the moon in the phase it is in tonight." }
    Scene { image: "SeleniteEclipse"; head: "Press Win+G for Eclipse"; body: "Notifications, blur and indexing step aside, and your PC switches to its performance profile until you are done playing." }
    Scene { image: "SeleniteDay"; head: "Every update can be undone"; body: "Selenite saves a restore point before anything changes. Go back from the Hub, or from the boot menu if the desktop won\u2019t start." }
    Scene { image: "SeleniteDusk"; head: "Bring your games"; body: "Steam is already here. Open the Hub to add Epic, GOG and others." }
}
