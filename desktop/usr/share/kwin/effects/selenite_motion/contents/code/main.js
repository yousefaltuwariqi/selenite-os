/* Selenite Motion: windows spring open and drop away when closed.
   The choice of which windows to animate follows KWin's own Scale effect by Vlad Zahorodnii.
   SPDX-License-Identifier: GPL-2.0-or-later */
"use strict";

const skip = ["ksmserver ksmserver", "ksmserver-logout-greeter ksmserver-logout-greeter", "ksplashqml ksplashqml"];

class Motion {
    constructor() {
        effect.configChanged.connect(this.load.bind(this));
        effect.animationEnded.connect(this.settle.bind(this));
        effects.windowAdded.connect(this.opened.bind(this));
        effects.windowClosed.connect(this.closed.bind(this));
        effects.windowDataChanged.connect(this.grabbed.bind(this));
        this.load();
    }
    load() { this.open = animationTime(260); this.fade = animationTime(130); this.close = animationTime(150); }
    wants(w) {
        if (effects.hasActiveFullScreenEffect || !w.visible || w.fullScreen) return false;
        if (w.windowClass === "plasmashell plasmashell" || w.windowClass === "plasmashell org.kde.plasmashell") return w.hasDecoration;
        if (skip.includes(w.windowClass)) return false;
        if (w.windowClass.startsWith("spectacle")) return false;
        if (w.hasDecoration) return true;
        if (w.popupWindow || w.lockScreen || w.outline || !w.managed) return false;
        return w.normalWindow || w.dialog;
    }
    glass(w, on) { w.setData(Effect.WindowForceBackgroundContrastRole, on); w.setData(Effect.WindowForceBlurRole, on); }
    settle(w) { this.glass(w, null); }
    stop(w, key) { if (w[key]) { cancel(w[key]); delete w[key]; } }
    opened(w) {
        if (!this.wants(w) || effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
        this.glass(w, true);
        w.motionIn = animate({ window: w, duration: this.open, animations: [
            { type: Effect.Scale, from: 0.84, curve: QEasingCurve.OutBack },
            { type: Effect.Translation, from: { value1: 0, value2: 26 }, curve: QEasingCurve.OutCubic },
            { type: Effect.Opacity, from: 0, curve: QEasingCurve.OutCubic, duration: this.fade }
        ] });
    }
    closed(w) {
        if (!this.wants(w) || w.skipsCloseAnimation || effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        this.stop(w, "motionIn");
        this.glass(w, true);
        w.motionOut = animate({ window: w, duration: this.close, curve: QEasingCurve.InCubic, animations: [
            { type: Effect.Scale, to: 0.88 },
            { type: Effect.Translation, to: { value1: 0, value2: 18 } },
            { type: Effect.Opacity, to: 0 }
        ] });
    }
    grabbed(w, role) {
        const key = role === Effect.WindowAddedGrabRole ? "motionIn" : role === Effect.WindowClosedGrabRole ? "motionOut" : "";
        if (key && w[key] && effect.isGrabbed(w, role)) { this.stop(w, key); this.settle(w); }
    }
}
new Motion();
