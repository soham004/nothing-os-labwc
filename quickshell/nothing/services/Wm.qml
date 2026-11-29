pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.WindowManager

// Compositor shim. Nought was written for Hyprland; this lets the same
// shell run on a stacking compositor (labwc) by answering the handful of
// questions the shell asks - which screen has focus, what windows exist,
// which workspace is active - from the generic Wayland protocols instead:
//
//   windows     wlr-foreign-toplevel   (Quickshell.Wayland ToplevelManager)
//   workspaces  ext-workspace-v1       (Quickshell.WindowManager)
//
// Under Hyprland every answer still comes from Hyprland, unchanged.
Singleton {
    id: root

    readonly property bool hypr: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""

    // ── Focus ────────────────────────────────────────────────────────
    // labwc does not say which output has focus. The screen of the last
    // activated window is the closest equivalent; it is remembered so a
    // panel taking keyboard focus (and the active window going null)
    // does not move the shell to another screen mid-interaction.
    readonly property var activeToplevel: ToplevelManager.activeToplevel
    property string lastScreen: ""
    onActiveToplevelChanged: {
        const s = root.activeToplevel?.screens?.[0]?.name ?? "";
        if (s !== "")
            root.lastScreen = s;
    }

    readonly property string focusedScreenName: {
        if (root.hypr)
            return Hyprland.focusedMonitor?.name ?? "";
        const screens = Quickshell.screens;
        if (root.lastScreen !== "" && screens.some(s => s.name === root.lastScreen))
            return root.lastScreen;
        return screens[0]?.name ?? "";
    }

    function isFocused(screen: var): bool {
        return root.focusedScreenName === (screen?.name ?? "");
    }

    readonly property string activeTitle: root.hypr
        ? (Hyprland.activeToplevel?.title ?? "")
        : (root.activeToplevel?.title ?? "")

    // ── Windows ──────────────────────────────────────────────────────
    readonly property var toplevels: Array.from(ToplevelManager.toplevels?.values ?? [])

    function windowsOn(screenName: string): var {
        return root.toplevels.filter(t => !t.minimized
            && (t.screens ?? []).some(s => s?.name === screenName));
    }

    // appId (lowercased) -> first toplevel with it, the generic
    // stand-in for Hyprland's class -> address map.
    readonly property var byAppId: {
        const out = {};
        for (const t of root.toplevels) {
            const id = String(t.appId ?? "").toLowerCase();
            if (id !== "" && !out[id])
                out[id] = t;
        }
        return out;
    }

    function focusAppId(appId: string): bool {
        const t = root.byAppId[String(appId).toLowerCase()];
        if (!t)
            return false;
        t.activate();
        return true;
    }

    // Hyprland's refreshes, as no-ops elsewhere (the Wayland models are
    // pushed by the compositor and never go stale).
    function refreshToplevels(): void { if (root.hypr) Hyprland.refreshToplevels(); }
    function refreshMonitors(): void { if (root.hypr) Hyprland.refreshMonitors(); }

    // ── Workspaces ───────────────────────────────────────────────────
    readonly property var workspaces: Array.from(WindowManager.windowsets ?? [])
    readonly property int workspaceCount: root.workspaces.length

    // 1-based, to match Hyprland workspace ids.
    readonly property int activeWorkspace: {
        if (root.hypr)
            return Hyprland.focusedWorkspace?.id ?? 1;
        const i = root.workspaces.findIndex(w => w.active);
        return i < 0 ? 1 : i + 1;
    }

    function gotoWorkspace(n: int): void {
        if (root.hypr) {
            Hyprland.dispatch(`gotoWorkspaceSafe(${n})`);
            return;
        }
        const w = root.workspaces[n - 1];
        if (w && w.canActivate !== false)
            w.activate();
    }
}
