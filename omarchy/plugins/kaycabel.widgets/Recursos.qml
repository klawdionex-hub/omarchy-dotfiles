import QtQuick
import QtQuick.Shapes
import qs.Commons
import "../kaycabel.estilo" as K

// CPU, memoria, disco, temperatura y batería. Lee el sistema cada 10 s, y solo
// mientras el widget está a la vista (tapado por ventanas = no lee nada).
Arrastrable {
  id: rec
  nombre: "recursos"
  width: 300
  height: 96

  readonly property var s: w.sistema
  onSeVeChanged: if (seVe) w.leerSistema()
  Timer {
    interval: 10000
    repeat: true
    running: rec.seVe
    onTriggered: rec.w.leerSistema()
  }

  component Anillo: Item {
    id: an
    property real valor: 0          // 0..1
    property string icono: ""
    property string etiqueta: ""
    width: 52; height: 72
    Shape {
      id: arco
      width: 48; height: 48
      anchors.horizontalCenter: parent.horizontalCenter
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        fillColor: "transparent"; strokeColor: K.Estilo.rellenoHover; strokeWidth: 4; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 24; centerY: 24; radiusX: 21; radiusY: 21; startAngle: 135; sweepAngle: 270 }
      }
      ShapePath {
        fillColor: "transparent"; strokeColor: an.valor > 0.85 ? "#ffffff" : rec.w.acento; strokeWidth: 4; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 24; centerY: 24; radiusX: 21; radiusY: 21; startAngle: 135; sweepAngle: Math.max(1, 270 * Math.min(1, an.valor)) }
      }
    }
    Texto { anchors.centerIn: arco; text: an.icono; font.pixelSize: 16; color: rec.w.textoTenue }
    Texto {
      anchors.top: arco.bottom
      anchors.topMargin: 3
      anchors.horizontalCenter: parent.horizontalCenter
      text: an.etiqueta
      font.pixelSize: 11
      font.bold: true
    }
  }

  Tarjeta {}

  Row {
    anchors.centerIn: parent
    spacing: 4
    Anillo { valor: rec.s.cpu; icono: "\u{F0EE0}"; etiqueta: Math.round(rec.s.cpu * 100) + "%" }
    Anillo { valor: rec.s.ram; icono: "\u{F035B}"; etiqueta: Math.round(rec.s.ram * 100) + "%" }
    Anillo { valor: rec.s.disco; icono: "\u{F02CA}"; etiqueta: Math.round(rec.s.disco * 100) + "%" }
    Anillo { valor: rec.s.temp / 100; icono: "\u{F050F}"; etiqueta: Math.round(rec.s.temp) + "°" }
    Anillo {
      valor: rec.s.bateria / 100
      icono: rec.s.cargando ? "\u{F0084}" : "\u{F0079}"
      etiqueta: Math.round(rec.s.bateria) + "%"
    }
  }
}
