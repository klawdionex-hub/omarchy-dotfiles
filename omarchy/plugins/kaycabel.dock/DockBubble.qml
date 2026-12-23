import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Commons as Commons

// Glassy bubble above the dock: music, volume and brightness.
Item {
  id: bubble

  property var window: null
  property bool wanted: false
  // Desactivada el 2026-12-22: el volumen y el brillo pasaron al panel de la
  // orilla derecha (kaycabel.deslizadores). Poner en false para recuperarla.
  property bool desactivada: true
  readonly property bool hovered: bubbleHover.hovered
  readonly property bool allowed: !!window && window.position === "bottom" && window.contentShown
    && !window.menuOpen && !window.dragging && !window.movingDock
  readonly property bool open: !desactivada && allowed && (wanted || hovered)

  readonly property color fg: Commons.Color.foreground
  readonly property color accent: Commons.Color.accent
  readonly property string iconFont: "JetBrainsMono Nerd Font"

  width: 380
  height: card.height
  visible: opacity > 0
  opacity: open ? 1 : 0
  scale: open ? 1 : 0.96
  transformOrigin: Item.Bottom
  Behavior on opacity { NumberAnimation { duration: Style.duration(open ? 180 : 120); easing.type: Easing.OutCubic } }
  Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

  onOpenChanged: if (open) brightnessRead.running = true

  // ---- Music ----
  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var player: {
    var list = bubble.players
    for (var i = 0; i < list.length; i++) if (list[i].isPlaying) return list[i]
    return list.length > 0 ? list[0] : null
  }

  // ---- Volume ----
  readonly property var sink: Pipewire.defaultAudioSink
  PwObjectTracker { objects: bubble.sink ? [bubble.sink] : [] }
  readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
  readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

  // ---- Brightness ----
  property int brightness: 50
  Process {
    id: brightnessRead
    command: ["brightnessctl", "-m"]
    stdout: StdioCollector {
      onStreamFinished: {
        var parts = String(text).split("\n")[0].split(",")
        var pct = parseInt(String(parts[3] || "").replace("%", ""))
        if (!isNaN(pct)) bubble.brightness = pct
      }
    }
  }
  property int pendingBrightness: -1
  Timer {
    id: brightnessApply
    interval: 60
    onTriggered: {
      if (bubble.pendingBrightness < 0) return
      Quickshell.execDetached(["brightnessctl", "-q", "set", Math.max(1, bubble.pendingBrightness) + "%"])
      bubble.pendingBrightness = -1
    }
  }

  HoverHandler { id: bubbleHover }

  Rectangle {
    id: card
    width: parent.width
    height: content.implicitHeight + 32
    radius: 26
    color: Qt.rgba(Commons.Color.background.r, Commons.Color.background.g, Commons.Color.background.b, 0.42)
    border.width: 1
    border.color: Qt.rgba(bubble.fg.r, bubble.fg.g, bubble.fg.b, 0.18)

    // Soft highlight across the top, like light on a bubble.
    Rectangle {
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
      height: parent.height / 2
      radius: parent.radius
      gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.10) }
        GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0) }
      }
    }

    Column {
      id: content
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
      spacing: 12

      // Now playing
      Row {
        width: parent.width
        spacing: 12

        Rectangle {
          width: 56; height: 56; radius: 16
          color: Qt.rgba(bubble.fg.r, bubble.fg.g, bubble.fg.b, 0.10)
          clip: true
          Image {
            anchors.fill: parent
            source: bubble.player && bubble.player.trackArtUrl ? bubble.player.trackArtUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: 112; sourceSize.height: 112
            visible: status === Image.Ready
          }
          Text {
            anchors.centerIn: parent
            visible: !(bubble.player && bubble.player.trackArtUrl)
            textFormat: Text.PlainText
            text: "\u{F075A}"
            color: bubble.fg
            font.family: bubble.iconFont
            font.pixelSize: 26
          }
        }

        Column {
          width: parent.width - 56 - controls.width - 24
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2
          Text {
            width: parent.width
            textFormat: Text.PlainText
            elide: Text.ElideRight
            text: bubble.player && bubble.player.trackTitle ? bubble.player.trackTitle : "Sin música"
            color: bubble.fg
            font.family: Style.font.family
            font.pixelSize: 15
            font.bold: true
          }
          Text {
            width: parent.width
            textFormat: Text.PlainText
            elide: Text.ElideRight
            text: bubble.player ? (bubble.player.trackArtist || bubble.player.identity || "") : "Abre Spotify para empezar"
            color: Qt.rgba(bubble.fg.r, bubble.fg.g, bubble.fg.b, 0.7)
            font.family: Style.font.family
            font.pixelSize: 13
          }
        }

        Row {
          id: controls
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4
          BubbleButton { glyph: "\u{F04AE}"; onClicked: if (bubble.player) bubble.player.previous() }
          BubbleButton {
            glyph: bubble.player && bubble.player.isPlaying ? "\u{F03E4}" : "\u{F040A}"
            big: true
            onClicked: if (bubble.player) bubble.player.togglePlaying()
          }
          BubbleButton { glyph: "\u{F04AD}"; onClicked: if (bubble.player) bubble.player.next() }
        }
      }

      // Volume
      BubbleSlider {
        width: parent.width
        glyph: bubble.muted || bubble.volume <= 0.001 ? "\u{F075F}" : "\u{F057E}"
        value: Math.min(1, bubble.volume)
        onGlyphClicked: if (bubble.sink && bubble.sink.audio) bubble.sink.audio.muted = !bubble.muted
        onMoved: function(v) {
          if (!bubble.sink || !bubble.sink.audio) return
          bubble.sink.audio.muted = false
          bubble.sink.audio.volume = v
        }
      }

      // Brightness
      BubbleSlider {
        width: parent.width
        glyph: "\u{F00DF}"
        value: bubble.brightness / 100
        onMoved: function(v) {
          bubble.brightness = Math.round(v * 100)
          bubble.pendingBrightness = bubble.brightness
          if (!brightnessApply.running) brightnessApply.start()
        }
      }
    }
  }

  component BubbleButton: Rectangle {
    id: btn
    property string glyph: ""
    property bool big: false
    signal clicked()
    width: big ? 44 : 36; height: width; radius: width / 2
    color: big ? Qt.rgba(bubble.fg.r, bubble.fg.g, bubble.fg.b, btnMouse.containsMouse ? 0.28 : 0.18)
               : Qt.rgba(bubble.fg.r, bubble.fg.g, bubble.fg.b, btnMouse.containsMouse ? 0.14 : 0)
    scale: btnMouse.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(90); easing.type: Easing.OutCubic } }
    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: btn.glyph
      color: bubble.fg
      font.family: bubble.iconFont
      font.pixelSize: btn.big ? 22 : 18
    }
    MouseArea { id: btnMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
  }

  component BubbleSlider: Item {
    id: sl
    property string glyph: ""
    property real value: 0
    signal moved(real v)
    signal glyphClicked()
    height: 28

    Text {
      id: icon
      width: 28
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignHCenter
      textFormat: Text.PlainText
      text: sl.glyph
      color: bubble.fg
      font.family: bubble.iconFont
      font.pixelSize: 18
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sl.glyphClicked() }
    }

    Item {
      id: track
      anchors { left: icon.right; leftMargin: 10; right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
      height: 24

      Rectangle {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 10; radius: 5
        color: Qt.rgba(bubble.fg.r, bubble.fg.g, bubble.fg.b, 0.14)
        Rectangle {
          width: Math.max(10, parent.width * Math.max(0, Math.min(1, sl.value)))
          height: parent.height; radius: parent.radius
          color: bubble.accent
          opacity: 0.9
        }
      }
      Rectangle {
        x: Math.max(0, Math.min(track.width - width, track.width * sl.value - width / 2))
        anchors.verticalCenter: parent.verticalCenter
        width: 18; height: 18; radius: 9
        color: bubble.fg
        scale: drag.pressed ? 1.15 : (drag.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: Style.duration(90); easing.type: Easing.OutCubic } }
      }
      MouseArea {
        id: drag
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function update(mx) { sl.moved(Math.max(0, Math.min(1, mx / track.width))) }
        onPressed: function(m) { update(m.x) }
        onPositionChanged: function(m) { if (pressed) update(m.x) }
        onWheel: function(w) { sl.moved(Math.max(0, Math.min(1, sl.value + (w.angleDelta.y > 0 ? 0.05 : -0.05)))) }
      }
    }
  }
}
