import QtQuick
import qs.Commons

// Clima (wttr.in, por la ubicación de la conexión, como el tablero).
// Pide datos solo si está a la vista y lo último tiene más de 30 minutos.
Arrastrable {
  id: clima
  nombre: "clima"
  width: 280
  height: 86

  readonly property var c: w.clima
  onSeVeChanged: if (seVe) w.pedirClima()
  Component.onCompleted: if (seVe) w.pedirClima()
  Timer {
    interval: 30 * 60 * 1000 + 2000
    repeat: true
    running: clima.seVe
    onTriggered: clima.w.pedirClima()
  }

  // Símbolos de texto de wttr.in (%x) -> íconos Nerd Font (Material Design)
  function icono(s, h) {
    var noche = h < 6 || h >= 19
    switch (s) {
      case "o": return noche ? "\u{F0594}" : "\u{F0599}"           // despejado
      case "m": return noche ? "\u{F0F31}" : "\u{F0595}"           // parcialmente nublado
      case "mm": case "mmm": return "\u{F0590}"                     // nublado
      case "=": return "\u{F0591}"                                  // niebla
      case "/": case ".": return "\u{F0597}"                        // llovizna
      case "//": case "///": return "\u{F0596}"                     // lluvia fuerte
      case "x": case "x/": return "\u{F067F}"                       // aguanieve
      case "*": case "*/": case "**": case "*/*": return "\u{F0598}" // nieve
      case "!/": case "/!/": case "*!*": return "\u{F067E}"         // tormenta
      default: return "\u{F0590}"
    }
  }

  Tarjeta {}

  Row {
    anchors.verticalCenter: parent.verticalCenter
    x: 16
    spacing: 14
    Texto {
      anchors.verticalCenter: parent.verticalCenter
      text: clima.c.ok ? clima.icono(clima.c.simbolo, clima.w.ahora.getHours()) : "\u{F0590}"
      font.pixelSize: 38
      color: clima.c.ok ? Qt.rgba(0.95, 0.95, 0.95, 1) : clima.w.textoTenue
    }
    Column {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 0
      Texto { text: clima.c.ok ? clima.c.temp : "—"; font.pixelSize: 22; font.bold: true }
      Texto {
        width: clima.width - 84
        elide: Text.ElideRight
        text: clima.c.ok ? clima.c.desc : "Sin datos"
        font.pixelSize: 12
      }
      Texto {
        visible: clima.c.ok
        width: clima.width - 84
        elide: Text.ElideRight
        text: "Sensación " + clima.c.sensacion + "  ·  \u{F058E} " + clima.c.humedad
        color: clima.w.textoTenue
        font.pixelSize: 11
      }
    }
  }
}
