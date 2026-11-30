"use strict";
// Dot Maximize: the window breaks into dots while it grows or shrinks, then settles at its new size.
// The movement follows KWin's Maximize effect, SPDX-FileCopyrightText: 2018 Vlad Zahorodnii, GPL-2.0-or-later
const ACCENT = "#f3531a";

class DotMaximize {
    constructor() {
        this.shader = 0;
        try {
            this.shader = effect.addFragmentShader(Effect.MapTexture, "morph.frag");
            if (this.shader) effect.setUniform(this.shader, "accent", ACCENT);
        } catch (e) { this.shader = 0; }
        effect.configChanged.connect(this.load.bind(this));
        effect.animationEnded.connect(w => w.setData(Effect.WindowForceBlurRole, null));
        effects.windowAdded.connect(this.manage.bind(this));
        for (const w of effects.stackingOrder) this.manage(w);
        this.load();
    }
    load() { this.time = animationTime(300); }
    manage(w) {
        w.windowMaximizedStateAboutToChange.connect(() => { if (w.visible) w.dotsOld = Object.assign({}, w.geometry); });
        w.windowMaximizedStateChanged.connect(() => this.go(w));
    }
    go(w) {
        if (!w.visible || !w.dotsOld || effects.hasActiveFullScreenEffect) return;
        if (w.dotsAnim) { cancel(w.dotsAnim); delete w.dotsAnim; }
        const o = w.dotsOld, n = w.geometry;
        if (o.width == n.width && o.height == n.height && o.x == n.x && o.y == n.y) return;
        const a = [
            { type: Effect.Size, from: { value1: o.width, value2: o.height }, to: { value1: n.width, value2: n.height } },
            { type: Effect.Translation, from: { value1: o.x - n.x - (n.width / 2 - o.width / 2), value2: o.y - n.y - (n.height / 2 - o.height / 2) }, to: { value1: 0, value2: 0 } }
        ];
        if (this.shader) a.push({ type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: "morph", from: 0, to: 1, curve: QEasingCurve.Linear });
        w.setData(Effect.WindowForceBlurRole, true);
        w.dotsAnim = animate({ window: w, curve: QEasingCurve.OutCubic, duration: this.time, keepAlive: false, animations: a });
    }
}
new DotMaximize();
