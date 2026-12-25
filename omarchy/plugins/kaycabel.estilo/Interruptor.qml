import QtQuick

// Fila con interruptor gris claro (encendido) / translúcido (apagado).
// Ejemplo:  Interruptor { glifo: "\u{F0335}"; nombre: "Reloj"; activo: x; onPulsado: x = !x }
Item {
  id: sw
  property string glifo: ""
  property string nombre: ""
  property bool activo: false
  signal pulsado()
  width: parent ? parent.width : 200
  height: 38
  Rectangle { anchors.fill: parent; radius: Estilo.radio.chico; color: area.containsMouse ? Estilo.rellenoHover : "transparent" }
  Row {
    anchors.verticalCenter: parent.verticalCenter
    x: Estilo.espacio.md; spacing: Estilo.espacio.md
    Icono { anchors.verticalCenter: parent.verticalCenter; glifo: sw.glifo; visible: sw.glifo !== ""; tono: sw.activo ? "normal" : "tenue" }
    Texto { anchors.verticalCenter: parent.verticalCenter; text: sw.nombre; font.pixelSize: Estilo.letra.media; tono: sw.activo ? "normal" : "tenue" }
  }
  Rectangle {
    anchors.right: parent.right; anchors.rightMargin: Estilo.espacio.md
    anchors.verticalCenter: parent.verticalCenter
    width: 34; height: 18; radius: 9
    color: sw.activo ? Estilo.activo : Estilo.rellenoFuerte
    Behavior on color { ColorAnimation { duration: Estilo.dur(Estilo.rapida) } }
    Rectangle {
      width: 14; height: 14; radius: 7
      anchors.verticalCenter: parent.verticalCenter
      x: sw.activo ? parent.width - width - 2 : 2
      color: sw.activo ? Estilo.sobreActivo : Qt.rgba(1, 1, 1, 0.7)
      Behavior on x { NumberAnimation { duration: Estilo.dur(Estilo.rapida); easing.type: Estilo.curva } }
    }
  }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sw.pulsado() }
}
