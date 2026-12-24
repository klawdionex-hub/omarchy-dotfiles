import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons

// Música (MPRIS: Spotify, navegador, cliamp...). Todo llega por eventos; la
// barrita de progreso solo avanza mientras suena y el widget está a la vista.
Arrastrable {
  id: mus
  nombre: "musica"
  width: 300
  height: 112

  readonly property var reproductores: Mpris.players ? Mpris.players.values : []
  readonly property var p: {
    var l = reproductores
    for (var i = 0; i < l.length; i++) if (l[i].isPlaying) return l[i]
    return l.length > 0 ? l[0] : null
  }
  readonly property bool sonando: !!p && p.isPlaying
  readonly property real avance: p && p.length > 0 ? Math.max(0, Math.min(1, p.position / p.length)) : 0

  Timer {
    interval: 1000
    repeat: true
    running: mus.sonando && mus.seVe && !!mus.p && mus.p.positionSupported
    onTriggered: if (mus.p) mus.p.positionChanged()
  }

  function tiempo(s) {
    s = Math.max(0, Math.floor(s || 0))
    var m = Math.floor(s / 60), r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

  Tarjeta {}

  // Portada redondeada (máscara estática: solo se recalcula al cambiar la imagen)
  Item {
    id: portada
    x: 13; y: 13
    width: 86; height: 86
    Image {
      id: img
      anchors.fill: parent
      source: mus.p && mus.p.trackArtUrl ? mus.p.trackArtUrl : "file://" + Quickshell.env("HOME") + "/.config/omarchy/plugins/kaycabel.bar/tablero-musica.jpg"
      sourceSize: Qt.size(172, 172)
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      visible: false
      layer.enabled: true
    }
    Rectangle { id: msk; anchors.fill: parent; radius: 14; visible: false; layer.enabled: true }
    MultiEffect {
      anchors.fill: parent
      source: img
      maskEnabled: true
      maskSource: msk
      opacity: mus.p ? 1 : 0.5
      visible: img.status === Image.Ready
    }
    Rectangle { anchors.fill: parent; radius: 14; color: Qt.rgba(1, 1, 1, 0.06); visible: img.status !== Image.Ready }
  }

  Column {
    x: portada.x + portada.width + 14
    y: 14
    width: mus.width - x - 14
    spacing: 2

    Texto {
      width: parent.width
      elide: Text.ElideRight
      text: mus.p ? (mus.p.trackTitle || "Sin título") : "Nada sonando"
      font.pixelSize: 14
      font.bold: true
    }
    Texto {
      width: parent.width
      elide: Text.ElideRight
      text: mus.p ? (mus.p.trackArtist || mus.p.identity || "") : "Abre Spotify o cliamp"
      color: mus.w.textoTenue
    }

    Item { width: 1; height: 8 }

    // Progreso
    Rectangle {
      width: parent.width
      height: 4
      radius: 2
      color: Qt.rgba(1, 1, 1, 0.12)
      visible: !!mus.p && mus.p.length > 0
      Rectangle {
        width: parent.width * mus.avance
        height: parent.height
        radius: 2
        color: mus.w.acento
      }
    }
    Item {
      width: parent.width
      height: 14
      visible: !!mus.p && mus.p.length > 0
      Texto { text: mus.tiempo(mus.p ? mus.p.position : 0); color: mus.w.textoTenue; font.pixelSize: 10 }
      Texto { anchors.right: parent.right; text: mus.tiempo(mus.p ? mus.p.length : 0); color: mus.w.textoTenue; font.pixelSize: 10 }
    }

    // Controles
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 18
      Repeater {
        model: [
          { icono: "\u{F04AE}", accion: "atras" },
          { icono: mus.sonando ? "\u{F03E4}" : "\u{F040A}", accion: "pausa" },
          { icono: "\u{F04AD}", accion: "siguiente" }
        ]
        Item {
          required property var modelData
          width: 24; height: 24
          Rectangle {
            anchors.fill: parent
            radius: 12
            color: modelData.accion === "pausa" ? Qt.rgba(1, 1, 1, area.containsMouse ? 0.34 : 0.24) : (area.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent")
          }
          Texto { anchors.centerIn: parent; text: modelData.icono; font.pixelSize: 15 }
          MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !!mus.p
            onClicked: {
              if (!mus.p) return
              if (modelData.accion === "atras") mus.p.previous()
              else if (modelData.accion === "siguiente") mus.p.next()
              else mus.p.togglePlaying()
            }
          }
        }
      }
    }
  }
}
