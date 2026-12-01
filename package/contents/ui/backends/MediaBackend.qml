import QtQuick
import org.kde.plasma.private.mpris as Mpris

// Now Playing backend (MPRIS, same model as the Plasma media applet).
// Shared with KdeControlPanelTahoe.
//
// Interface:
//   hasPlayer, playing, title, artist, album, artUrl, identity, appIcon
//   canGoNext, canGoPrevious, canSeek, canRaise, length / position (µs)
//   players — model (row 0 = automatic "multiplexer"), roles: identity, desktopEntry,
//             iconName, container, isMultiplexer …
//   playPause(), next(), previous(), seek(µs), updatePosition(), selectPlayer(row), raise()
QtObject {
    id: backend

    readonly property var players: Mpris.Mpris2Model {}
    readonly property var player: players.currentPlayer

    readonly property bool hasPlayer: !!player
    readonly property bool playing: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string identity: hasPlayer ? player.identity : ""
    readonly property string title: hasPlayer ? (player.track || player.identity) : ""
    readonly property string artist: hasPlayer ? (player.artist || player.album || "") : ""
    readonly property string album: hasPlayer ? player.album : ""
    readonly property string artUrl: hasPlayer ? player.artUrl : ""
    // desktopEntry is usually also the application's icon name (e.g. "google-chrome").
    readonly property string appIcon: hasPlayer ? (player.desktopEntry || player.iconName) : ""

    readonly property bool canGoNext: hasPlayer && player.canGoNext
    readonly property bool canGoPrevious: hasPlayer && player.canGoPrevious
    readonly property bool canSeek: hasPlayer && player.canSeek && player.length > 0
    readonly property bool canRaise: hasPlayer && player.canRaise
    readonly property real length: hasPlayer ? player.length : 0
    readonly property real position: hasPlayer ? player.position : 0

    function playPause() {
        if (hasPlayer) player.PlayPause();
    }

    function next() {
        if (canGoNext) player.Next();
    }

    function previous() {
        if (canGoPrevious) player.Previous();
    }

    function seek(microseconds) {
        if (canSeek) player.position = Math.round(microseconds);
    }

    // MPRIS does not push position updates; poll while it is visible.
    function updatePosition() {
        if (hasPlayer) player.updatePosition();
    }

    function selectPlayer(row) {
        players.currentIndex = row;
    }

    function raise() {
        if (canRaise) player.Raise();
    }
}
