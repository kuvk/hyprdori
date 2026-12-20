pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config

// Notification daemon. Tracked notifications are the
// history shown in the control center; `popups` are the ones on screen.
Singleton {
    id: root

    property bool dnd: false
    property var popups: []
    // a popup's reply box has the keyboard (the popups window takes focus)
    property bool replying: false
    property var arrivals: ({}) // notification id -> Date

    readonly property var list: server.trackedNotifications.values
    readonly property int count: list.length

    // Notifications grouped by app, newest group and newest first:
    // [{ app, icon, list: [Notification] }]
    readonly property var groups: {
        const byApp = new Map();
        for (const n of list.slice().reverse()) {
            const app = appNameOf(n);
            if (!byApp.has(app))
                byApp.set(app, { app: app, icon: appIconOf(n), list: [] });
            byApp.get(app).list.push(n);
        }
        return Array.from(byApp.values());
    }

    function clearGroup(app: string): void {
        for (const n of list.slice())
            if (appNameOf(n) === app)
                n.dismiss();
    }

    // Web apps (hyprdori-webapp) notify as their browser ("Brave"), with the site
    // ("web.whatsapp.com", sometimes as a link) on the body's first line.
    // That site names the web app, whose name and icon are shown instead,
    // and the line is dropped. Sites without a web app stay as they are.
    readonly property var siteLine: /^\s*(<a\b[^>]*>)?(https?:\/\/)?((?:[\w-]+\.)+[a-z]{2,})(:\d+)?(\/\S*)?(<\/a>)?((\s*(\n|<br\s*\/?>))+|\s*$)/i

    // The site a browser's notification comes from ("netflix.com"), else ""
    function siteOf(n: Notification): string {
        if (!/chrom|brave|vivaldi|edge|opera/i.test(n.appName + " " + n.desktopEntry))
            return "";
        const m = n.body.match(siteLine);
        return m ? m[3].toLowerCase().replace(/^www\./, "") : "";
    }

    function webAppOf(n: Notification): var {
        const host = siteOf(n);
        if (!host)
            return null;
        return DesktopEntries.applications.values.find(e => e.execString.includes(" launch ") && e.execString.toLowerCase().includes(host)) ?? null;
    }

    function appNameOf(n: Notification): string {
        return webAppOf(n)?.name || n.appName || "Notifications";
    }

    function appIconOf(n: Notification): string {
        return webAppOf(n)?.icon || n.appIcon;
    }

    // Shell glyphs for Hyprdori's own scripts, matching the bar and Control
    // Center. Add a script here by its name in hyprdori-notify.
    readonly property var appGlyphs: ({
            "Theme": Icons.palette,
            "Wallpapers": Icons.image,
            "Screenshot": Icons.screenshot,
            "Screen recording": Icons.video,
            "Bluetooth": Icons.bluetooth,
            "Web apps": Icons.globe,
            "Graphics": Icons.gpu
        })

    // Their color: the accent, but Graphics in the bar graphics icon's colors. A card naming the
    // dGPU's state takes that state's color, even once the card has moved on (it can wake for a
    // second only); the rest, and the Control Center's group, the state now.
    function glyphColor(app: string, summary: string): color {
        if (app !== "Graphics")
            return Theme.accent;
        return summary.startsWith("dGPU ") ? Hues.gpuState(summary.slice(5)) : Hues.gpu;
    }

    // The body is markup (the notification spec's), and its pictures are kept only from a local
    // file: Qt loads a picture from wherever it points, so a website or a nearby device's name
    // could otherwise make the shell fetch an address of its choosing. Browsers write a page's
    // picture to a file of their own and point there. A picture with no src, more than one, or any
    // other (http, a host, a relative or encoded one) is dropped.
    function localPicture(tag: string): bool {
        const src = /\ssrc\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/gi;
        const found = [];
        for (let m = src.exec(tag); m; m = src.exec(tag))
            found.push(m[1] ?? m[2] ?? m[3]);
        return found.length === 1 && /^(file:\/\/\/|\/(?!\/))/i.test(found[0]);
    }

    function bodyOf(n: Notification): string {
        const body = n.body.replace(/<img\b[^>]*>/gi, tag => localPicture(tag) ? tag : "");
        return webAppOf(n) ? body.replace(siteLine, "").trim() : body;
    }

    function dismissPopup(n: Notification): void {
        popups = popups.filter(p => p !== n);
    }

    function clearAll(): void {
        for (const n of list.slice())
            n.dismiss();
        popups = [];
    }

    // A website can ask that its notification stay until clicked, which Chromium sends as
    // critical. Right for a call (WhatsApp), not for these sites' suggestions (Netflix's): theirs
    // are treated as normal, so they time out, aren't outlined in red and wait out Do Not Disturb
    readonly property var notUrgentSites: ["netflix.com"]

    function isCritical(n: Notification): bool {
        return n.urgency === NotificationUrgency.Critical && !notUrgentSites.includes(siteOf(n));
    }

    // Seconds a popup stays up; critical ones stay until closed
    function timeoutFor(n: Notification): int {
        return isCritical(n) ? 0 : Config.notificationTimeout;
    }

    function relativeTime(n: Notification, now: date): string {
        const t = arrivals[n.id];
        if (!t)
            return "";
        const mins = Math.floor((now - t) / 60000);
        if (mins < 1)
            return "now";
        if (mins < 60)
            return `${mins}m`;
        const hours = Math.floor(mins / 60);
        return hours < 24 ? `${hours}h` : `${Math.floor(hours / 24)}d`;
    }

    NotificationServer {
        id: server

        keepOnReload: true
        actionsSupported: true
        // a reply box for apps that ask for one (Notification.hasInlineReply)
        inlineReplySupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        imageSupported: true
        persistenceSupported: true
        // kept in Notification.hints: the shell's scripts mark key hints as x-hyprdori.hint
        extraHints: ["category"]

        onNotification: n => {
            n.tracked = true;
            const arrivals = Object.assign({}, root.arrivals);
            arrivals[n.id] = new Date();
            root.arrivals = arrivals;
            n.closed.connect(() => root.dismissPopup(n));
            // kept from before a reload of the shell (lastGeneration): back in the history, not
            // shown again
            if (n.lastGeneration)
                return;
            if (!root.dnd || root.isCritical(n))
                root.popups = [...root.popups.filter(p => p.id !== n.id), n];
        }
    }
}
