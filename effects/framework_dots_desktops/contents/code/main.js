"use strict";
// Dot Wipe: switching virtual desktops sweeps the old windows away as dots and forms the new ones behind.
// A touchpad or touchscreen swipe drives the sweep as you move, then finishes it (or turns it back) when you let go.
// Which windows take part follows KWin's Fade Desktop effect, SPDX-FileCopyrightText: 2018 Vlad Zahorodnii, GPL-2.0-or-later
const ACCENT = "#f3531a";

class DotWipe {
    constructor() {
        this.shader = 0;
        this.blurred = [];      // see-through windows given blur for the sweep
        this.swipe = null;      // during a swipe: { from, to, way, p, held: [[window, arriving]] }
        try {
            this.shader = effect.addFragmentShader(Effect.MapTexture, "wipe.frag");
            if (this.shader) effect.setUniform(this.shader, "accent", ACCENT);
        } catch (e) { this.shader = 0; }
        effect.configChanged.connect(this.load.bind(this));
        effect.isActiveFullScreenEffectChanged.connect(this.blur.bind(this));
        effects.desktopChanged.connect(this.changed.bind(this));
        effects.desktopChanging.connect(this.changing.bind(this));
        effects.desktopChangingCancelled.connect(this.cancelled.bind(this));
        // a window that's gone for good can't be un-blurred: forget it (calling it would throw)
        effects.windowDeleted.connect(w => { const i = this.blurred.indexOf(w); if (i >= 0) this.blurred.splice(i, 1); });
        this.load();
    }
    load() { this.time = animationTime(1140); }   // about 0.8 s with KDE's animation speed at 0.7; the speed slider scales it
    // While a full-screen effect runs KWin drops the blur of every window not marked to keep it, so the glass would
    // vanish for the whole switch. Mark the windows on screen; KWin still only blurs where a window asked for it.
    blur() {
        if (effect.isActiveFullScreenEffect) return;
        for (const w of this.blurred) {
            try { if (w && !w.deleted && typeof w.setData === "function") { w.setData(Effect.WindowForceBlurRole, null); w.setData(Effect.WindowForceBackgroundContrastRole, null); } }
            catch (e) { }     // closed during the sweep and already cleaned up by KWin
        }
        this.blurred = [];
    }
    glass(w) {
        if (this.blurred.indexOf(w) >= 0) return;
        w.setData(Effect.WindowForceBlurRole, true); w.setData(Effect.WindowForceBackgroundContrastRole, true);
        this.blurred.push(w);
    }
    // Which way the desktops are laid out: [1, 0] is to the right, [0, 1] is down
    static way(from, to) {
        const cols = Math.max(1, effects.desktopGridWidth || 1), a = (from ? from.x11DesktopNumber : 1) - 1, b = (to ? to.x11DesktopNumber : 1) - 1;
        const dx = b % cols - a % cols, dy = Math.floor(b / cols) - Math.floor(a / cols);
        return Math.abs(dy) > Math.abs(dx) ? [0, dy < 0 ? -1 : 1] : [dx < 0 ? -1 : 1, 0];
    }
    // Where the window is along the sweep: start, then the change across its width and height
    static place(w, way) {
        const s = w.screen && w.screen.geometry && w.screen.geometry.width ? w.screen.geometry : effects.virtualScreenGeometry, g = w.geometry;
        if (way[0]) { const x = (g.x - s.x) / s.width, d = g.width / s.width; return way[0] > 0 ? [1 - x, -d, 0] : [x, d, 0]; }
        const y = (g.y - s.y) / s.height, d = g.height / s.height;
        return way[1] > 0 ? [1 - y, 0, -d] : [y, 0, d];
    }
    // The animations for one window, from one point of the sweep to another (0: not started, 1: done)
    parts(w, arriving, way, from, to) {
        if (!this.shader) return [{ type: Effect.Opacity, from: arriving ? from : 1 - from, to: arriving ? to : 1 - to }];
        const p = DotWipe.place(w, way), fixed = (uniform, v) => ({ type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: uniform, from: v, to: v });
        return [{ type: Effect.ShaderUniform, fragmentShader: this.shader, uniform: "wipe", from: from, to: to },
                fixed("arriving", arriving ? 1 : 0), fixed("start", p[0]), fixed("across", p[1]), fixed("down", p[2]),
                // The shader ignores this, but it makes KWin treat the window as see-through and redraw what's behind it
                { type: Effect.Opacity, from: arriving ? from : 1 - from, to: arriving ? to : 1 - to }];
    }
    run(w, arriving, way, start) {
        start = start || 0;
        const other = arriving ? "wipeOut" : "wipeIn", mine = arriving ? "wipeIn" : "wipeOut";
        if (w[other]) {
            if (redirect(w[other], Effect.Backward)) return;    // switched back halfway: turn around
            cancel(w[other]); delete w[other];
        }
        if (w[mine]) {
            if (redirect(w[mine], Effect.Forward)) return;
            cancel(w[mine]); delete w[mine];
        }
        this.glass(w);
        // a swipe already took it partway: finish from there
        w[mine] = animate({ window: w, curve: start > 0 ? QEasingCurve.OutSine : QEasingCurve.InOutSine, duration: start > 0 ? this.rest(1 - start) : this.time,
                            fullScreen: true, keepAlive: false, animations: this.parts(w, arriving, way, start, 1) });
    }
    // How long to finish the part of the sweep a swipe left over: in step with the distance, but never a snap
    rest(left) { return Math.round(this.time * (0.3 + 0.7 * Math.max(0, Math.min(1, left)))); }
    // ---- swipes ----
    static neighbour(desk, way) {
        const cols = Math.max(1, effects.desktopGridWidth || 1), rows = Math.max(1, effects.desktopGridHeight || 1), i = desk.x11DesktopNumber - 1;
        const c = i % cols + way[0], r = Math.floor(i / cols) + way[1];
        if (c < 0 || c >= cols || r < 0 || r >= rows) return null;
        const n = r * cols + c + 1;
        return effects.desktops.find(d => d.x11DesktopNumber === n) || null;
    }
    unhold(w) { if (w.held !== undefined) { cancel(w.held); delete w.held; } }
    // Following the fingers: the touchpad (and more so a touchscreen) reports the swipe in uneven bursts, and moving
    // the sweep on each report made it stop and start. So it moves at a steady pace instead: at most every STEP ms it
    // heads for where the fingers are now, at an even speed over GLIDE ms. The glide outlasts the step, so the sweep is
    // always on its way to the newest point and only its speed changes, gently. (Moving the held sweep, rather than
    // rebuilding it, also keeps the windows from flickering.)
    static get STEP() { return 30; }
    static get GLIDE() { return 45; }
    hold(w, arriving, way, p) {
        if (w.held !== undefined && w.heldArriving === arriving) {
            if (Date.now() - w.heldT < DotWipe.STEP || Math.abs(p - w.heldAt) < 0.0005) return;
            const ids = [].concat(w.held), wipe = ids[0], fade = ids[ids.length - 1];
            let ok = retarget(wipe, this.shader ? p : arriving ? p : 1 - p, DotWipe.GLIDE);
            if (ok && fade !== wipe) ok = retarget(fade, arriving ? p : 1 - p, DotWipe.GLIDE);
            if (ok) { w.heldAt = p; w.heldT = Date.now(); return; }
        }
        this.unhold(w);
        for (const k of ["wipeIn", "wipeOut"]) if (w[k]) { cancel(w[k]); delete w[k]; }
        this.glass(w);
        w.held = set({ window: w, duration: 1, curve: QEasingCurve.Linear, fullScreen: true, keepAlive: false, animations: this.parts(w, arriving, way, p, p) });
        w.heldArriving = arriving; w.heldAt = p; w.heldT = Date.now();
    }
    // ---- the window glow (the framework_dots_glow script's see-through layer over everything) ----
    // KWin tells only effects about a swipe in progress, so the glow would keep outlining a window this sweep is taking
    // away. Its outline fades with the sweep, at the same steady pace (back in if you swipe back); when the switch
    // happens the glow script sends its bees round the screen to the window on the new desktop.
    static isGlow(w) { return String(w.caption).indexOf("framework-dots-glow") === 0; }
    glowTo(v) {
        for (const g of effects.stackingOrder) {
            if (!DotWipe.isGlow(g)) continue;
            if (g.glowOff !== undefined) {
                if (Date.now() - g.glowT < DotWipe.STEP || Math.abs(v - g.glowAt) < 0.01) continue;
                if (retarget(g.glowOff, v, DotWipe.GLIDE)) { g.glowAt = v; g.glowT = Date.now(); continue; }
                cancel(g.glowOff); delete g.glowOff;
            }
            if (g.glowOn !== undefined) { cancel(g.glowOn); delete g.glowOn; }
            g.glowOff = set({ window: g, duration: 1, curve: QEasingCurve.Linear, keepAlive: false, animations: [{ type: Effect.Opacity, from: v, to: v }] });
            g.glowAt = v; g.glowT = Date.now();
        }
    }
    showGlow() {
        for (const g of effects.stackingOrder) {
            if (!DotWipe.isGlow(g) || g.glowOff === undefined) continue;
            const from = g.glowAt; cancel(g.glowOff); delete g.glowOff;
            g.glowOn = animate({ window: g, duration: Math.round(220 * (1 - from)) + 1, keepAlive: false, animations: [{ type: Effect.Opacity, from: from, to: 1 }] });
        }
    }
    dropSwipe() { if (this.swipe) for (const h of this.swipe.held) this.unhold(h[0]); this.swipe = null; this.lastStep = 0; }
    // offset: how far the swipe has gone, in desktops (x across, y down)
    changing(cur, offset, moving) {
        if (effects.hasActiveFullScreenEffect && !effect.isActiveFullScreenEffect) return;
        if (!cur || !offset) return;
        const now = Date.now(), gap = this.lastStep ? now - this.lastStep : 16;
        const across = Math.abs(offset.x) >= Math.abs(offset.y), d = across ? offset.x : offset.y;
        const way = across ? [d < 0 ? -1 : 1, 0] : [0, d < 0 ? -1 : 1];
        const to = d === 0 ? null : DotWipe.neighbour(cur, way), want = Math.min(1, Math.abs(d));
        if (!to) { this.dropSwipe(); this.showGlow(); return; }  // at the edge, or back at the start
        if (this.swipe && (this.swipe.from !== cur || this.swipe.to !== to)) this.dropSwipe();   // changed direction
        // A touchscreen reaches the end of the swipe after a short drag, so following it exactly finished the sweep
        // before the fingers lifted and it looked instant. Follow at most one whole sweep per 0.4 of the switch time;
        // a fast flick then leaves the rest for the finish.
        const was = this.swipe ? this.swipe.p : 0, most = Math.min(gap, 100) / (this.time * 0.4);
        const p = Math.max(was - most, Math.min(was + most, want));
        this.lastStep = now;
        this.glowTo(1 - p);
        const held = [];
        for (const w of effects.stackingOrder) {
            if (w == moving || w.minimized || !w.isOnActivity(effects.currentActivity) || DotWipe.isGlow(w)) continue;
            const before = w.isOnDesktop(cur), after = w.isOnDesktop(to);
            if (before != after) { this.hold(w, after, way, p); held.push([w, after]); }
            else if (before) this.glass(w);                        // staying put, like the bar and dock: keep its glass
        }
        this.swipe = { from: cur, to: to, way: way, p: p, held: held };
    }
    // let go before switching: the sweep runs back
    cancelled() {
        this.showGlow();
        const sw = this.swipe; if (!sw) return;
        this.swipe = null; this.lastStep = 0;
        for (const h of sw.held) {
            const w = h[0]; if (w.deleted) { this.unhold(w); continue; }
            const held = w.held; delete w.held;                     // start the way back, then let go of the hold, so nothing flashes
            const back = animate({ window: w, curve: QEasingCurve.OutSine, duration: this.rest(sw.p), fullScreen: true, keepAlive: false,
                                   animations: this.parts(w, h[1], sw.way, sw.p, 0) });
            w[h[1] ? "wipeIn" : "wipeOut"] = back;
            if (held !== undefined) cancel(held);
        }
    }
    changed(from, to, moving, screen) {
        // the end of a swipe to the desktop it was showing: carry on from where the finger left it
        const sw = this.swipe, carry = sw && sw.from === from && sw.to === to ? sw : null;
        this.swipe = null; this.lastStep = 0;
        const held = sw ? sw.held.map(h => h[0]) : [], olds = held.map(w => { const a = w.held; delete w.held; return a; });
        const letGo = () => olds.forEach(a => { if (a !== undefined) cancel(a); });   // after the new sweep has started
        this.showGlow();
        if (effects.hasActiveFullScreenEffect && !effect.isActiveFullScreenEffect) { letGo(); return; }
        const way = carry ? carry.way : DotWipe.way(from, to);
        for (const w of effects.stackingOrder) {
            if (w == moving || (screen && w.screen !== screen) || w.minimized || !w.isOnActivity(effects.currentActivity) || DotWipe.isGlow(w)) continue;
            const before = w.isOnDesktop(from), after = w.isOnDesktop(to);
            if (before != after) this.run(w, after, way, carry ? carry.p : 0);
            else if (before) this.glass(w);
        }
        letGo();
    }
}
new DotWipe();
