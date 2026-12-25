import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Visualizador de audio: barras espejo que crecen desde el centro (como el de
// Caelestia), en blanco y gris. Lo que suena en PipeWire (Spotify, un video del
// navegador, un juego...) lo analiza cava.
//
// Ahorro de energía: cava SOLO corre mientras algo está sonando (MPRIS) y el
// widget está a la vista. Con la música en pausa o una ventana encima, cava se
// cierra y las barras quedan quietas, sin gastar nada.
Arrastrable {
  id: vis
  nombre: "visualizador"
  width: 300
  height: 96

  readonly property int nBarras: 24
  property var valores: []          // 0..1 por barra

  // ¿Suena algo? (cualquier reproductor MPRIS reproduciendo)
  readonly property var reproductores: Mpris.players ? Mpris.players.values : []
  readonly property bool suena: {
    var l = reproductores
    for (var i = 0; i < l.length; i++) if (l[i].isPlaying) return true
    return false
  }
  readonly property bool activo: seVe && suena && w.hayCava
  onActivoChanged: if (!activo) apagar.restart()
  // Al detenerse, las barras bajan suavemente una vez y se quedan quietas
  Timer { id: apagar; interval: 60; onTriggered: vis.valores = [] }

  Process {
    id: cava
    running: vis.activo
    command: ["cava", "-p", Qt.resolvedUrl("cava.conf").toString().replace("file://", "")]
    stdout: SplitParser {
      onRead: function(linea) {
        var p = linea.split(";")
        var v = []
        for (var i = 0; i < vis.nBarras; i++) {
          var n = parseInt(p[i])
          v.push(isNaN(n) ? 0 : Math.max(0, Math.min(1, n / 100)))
        }
        vis.valores = v
      }
    }
  }

  Tarjeta {}

  // Barras
  Row {
    id: fila
    anchors.centerIn: parent
    height: parent.height - 26
    spacing: 4
    readonly property real anchoBarra: (vis.width - 32 - spacing * (vis.nBarras - 1)) / vis.nBarras

    Repeater {
      model: vis.nBarras
      Item {
        required property int index
        readonly property real v: vis.valores.length ? vis.valores[index] : 0
        width: fila.anchoBarra
        height: fila.height
        Rectangle {
          anchors.centerIn: parent
          width: parent.width
          // Mínimo: un puntito, para que se vea el widget aunque no suene nada
          height: Math.max(width, parent.height * parent.v)
          radius: width / 2
          color: Qt.rgba(1, 1, 1, 0.30 + 0.60 * parent.v)
          // Solo se anima la bajada al detener (no corre mientras cava manda datos)
          Behavior on height {
            enabled: !vis.activo
            NumberAnimation { duration: Style.duration(260); easing.type: K.Estilo.curva }
          }
        }
      }
    }
  }

  // Aviso si cava no está instalado
  Texto {
    anchors.centerIn: parent
    visible: !vis.w.hayCava
    text: "Falta instalar cava"
    color: vis.w.textoTenue
  }
}
