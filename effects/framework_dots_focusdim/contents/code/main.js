"use strict";
// Dot Focus Dim: while a Focus Timer round runs, every ordinary window except the one you're using fades a little,
// so the window in the glow ring stands out. The Focus Timer switches it with kwinrc [Effect-framework_dots_focusdim]
// Active plus a reconfigure; it does nothing otherwise.
const LEVEL = 0.62;        // brightness of the other windows
const SAT = 0.55;          // and how much colour they keep

class FocusDim {
    constructor() {
        this.on = false;
        effect.configChanged.connect(this.load.bind(this));
        effects.windowActivated.connect(this.all.bind(this));
        effects.windowAdded.connect(w => { this.watch(w); this.one(w); });
        effects.windowDeleted.connect(w => { delete w.fdDim; });
        effects.desktopChanged.connect(this.all.bind(this));
        for (const w of effects.stackingOrder) this.watch(w);
        this.load();
    }
    load() { this.time = animationTime(500); this.on = effect.readConfig("Active", false) === true || effect.readConfig("Active", false) === "true"; this.all(); }
    watch(w) { if (w.minimizedChanged) w.minimizedChanged.connect(() => this.one(w)); }
    wants(w) {
        const a = effects.activeWindow;
        if (!this.on || !w.normalWindow || w.minimized || w.deleted || w === a) return false;
        if (a && (w.transientFor === a || a.transientFor === w)) return false;     // the window's own dialogs, or its parent
        return true;
    }
    one(w) {
        const want = this.wants(w);
        if (want && !w.fdDim) {
            if (w.fdBack) { cancel(w.fdBack); delete w.fdBack; }
            w.fdDim = set({ window: w, duration: this.time, curve: QEasingCurve.InOutSine, animations: [
                { type: Effect.Brightness, from: 1.0, to: LEVEL }, { type: Effect.Saturation, from: 1.0, to: SAT }] });
        } else if (!want && w.fdDim) {
            cancel(w.fdDim); delete w.fdDim;
            if (!w.deleted) w.fdBack = animate({ window: w, duration: this.time, curve: QEasingCurve.InOutSine, animations: [
                { type: Effect.Brightness, from: LEVEL, to: 1.0 }, { type: Effect.Saturation, from: SAT, to: 1.0 }] });
        }
    }
    all() { for (const w of effects.stackingOrder) this.one(w); }
}
new FocusDim();
