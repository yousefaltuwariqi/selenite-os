// Selenite desktop: one full-width taskbar, Start and apps in the centre.
for (const d of desktopsForActivity(currentActivity())) {
    d.wallpaperPlugin = "org.selenite.sky";
}
const panel = new Panel;
panel.location = "bottom";
panel.height = 48;
panel.lengthMode = "fill";
panel.floating = false;
panel.opacity = "adaptive";

panel.addWidget("org.kde.plasma.panelspacer");
panel.addWidget("org.selenite.start");
const tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", ["applications:org.kde.dolphin.desktop", "applications:firefox.desktop", "applications:steam.desktop", "applications:org.kde.discover.desktop"]);
tasks.writeConfig("fill", false);
tasks.writeConfig("iconSpacing", 1);
tasks.writeConfig("maxStripes", 1);
panel.addWidget("org.kde.plasma.panelspacer");
panel.addWidget("org.kde.plasma.systemtray");
const clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("dateDisplayFormat", "BelowTime");
clock.writeConfig("autoFontAndSize", false);
clock.writeConfig("fontFamily", "Figtree");
clock.writeConfig("fontSize", 10);
clock.writeConfig("fontWeight", 500);
const peek = panel.addWidget("org.kde.plasma.showdesktop");
peek.currentConfigGroup = ["General"];
peek.writeConfig("icon", "selenite-peek");
