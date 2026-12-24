import QtQuick
import qs.Commons
import qs.Commons as Commons

// Reloj grande con la fecha, sin tarjeta, con una sombra suave
Arrastrable {
  id: reloj
  nombre: "reloj"
  width: col.implicitWidth
  height: col.implicitHeight

  component ConSombra: Item {
    property alias text: frente.text
    property alias font: frente.font
    property alias color: frente.color
    implicitWidth: frente.implicitWidth
    implicitHeight: frente.implicitHeight
    Text { x: 1; y: 2; textFormat: Text.PlainText; text: frente.text; font: frente.font; color: Qt.rgba(0, 0, 0, 0.35) }
    Text { id: frente; textFormat: Text.PlainText; color: Commons.Color.foreground; font.family: Style.font.family }
  }

  Column {
    id: col
    spacing: -4
    ConSombra {
      text: Qt.formatTime(reloj.w.ahora, "HH:mm")
      font.family: Style.font.family
      font.pixelSize: 76
      font.weight: Font.Light
    }
    ConSombra {
      x: 4
      text: reloj.w.mayuscula(reloj.w.ahora.toLocaleDateString(reloj.w.idioma, "dddd, d 'de' MMMM"))
      font.family: Style.font.family
      font.pixelSize: 17
      color: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.85)
    }
  }
}
