pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? true
    readonly property bool micMuted: source?.audio?.muted ?? true

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    // Microphones and other inputs (not apps' recording streams)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && n.type === PwNodeType.AudioSource)

    // Application streams feeding the default sink
    readonly property var streams: linkTracker.linkGroups.map(g => g.source).filter(n => n?.audio && n.isStream)

    readonly property string icon: {
        if (muted)
            return Icons.volumeMuted;
        const name = (sink?.name ?? "") + (sink?.description ?? "");
        if (/head(set|phone)|bluez/i.test(name))
            return Icons.headphones;
        if (volume < 0.34)
            return Icons.volumeOff;
        if (volume < 0.67)
            return Icons.volumeLow;
        return Icons.volumeHigh;
    }


    function setVolume(node: PwNode, value: real): void {
        if (!node?.ready || !node.audio)
            return;
        node.audio.muted = false;
        node.audio.volume = Math.max(0, Math.min(1.2, value));
    }

    // Audio on or off (the volume dropdown's switch, a right click on the bar's icon): off mutes
    // the output and the microphone; on unmutes the output and gives the microphone back the
    // state it had before
    property bool micMutedBefore: true

    function toggleAudio(): void {
        if (!sink?.ready || !sink.audio)
            return;
        if (!muted) {
            micMutedBefore = micMuted;
            sink.audio.muted = true;
            if (source?.ready && source.audio)
                source.audio.muted = true;
        } else {
            sink.audio.muted = false;
            if (source?.ready && source.audio)
                source.audio.muted = micMutedBefore;
        }
    }

    function toggleMute(node: PwNode): void {
        if (node?.ready && node.audio)
            node.audio.muted = !node.audio.muted;
    }

    function setDefaultSink(node: PwNode): void {
        Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultSource(node: PwNode): void {
        Pipewire.preferredDefaultAudioSource = node;
    }

    function nodeName(node: PwNode): string {
        return node?.description || node?.nickname || node?.properties?.["application.name"] || node?.name || "Unknown";
    }

    PwNodeLinkTracker {
        id: linkTracker

        node: root.sink
    }

    // Bind every node we read volume from, otherwise pipewire won't report it
    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks, ...root.sources, ...root.streams]
    }
}
