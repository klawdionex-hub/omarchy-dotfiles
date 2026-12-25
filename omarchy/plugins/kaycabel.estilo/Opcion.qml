import QtQuick

// Fila de menú: ícono + nombre (+ flecha si abre algo más).
// Ejemplo:  Opcion { glifo: "\u{F027C}"; nombre: "Fondo y estilo"; flecha: true; onPulsado: ... }
Item {
  id: op
  property string glifo: ""
  property string nombre: ""
  property string detalle: ""          // texto tenue a la derecha
  property bool flecha: false
  property bool marcada: false         // fila seleccionada/abierta
  readonly property bool encima: area.containsMouse
  signal pulsado()
  width: parent ? parent.width : 200
  height: 38
  Rectangle {
    anchors.fill: parent
    radius: Estilo.radio.chico
    color: area.containsMouse || op.marcada ? Estilo.rellenoHover : "transparent"
    Behavior on color { ColorAnimation { duration: Estilo.dur(Estilo.rapida) } }
  }
  Row {
    anchors.verticalCenter: parent.verticalCenter
    x: Estilo.espacio.md; spacing: Estilo.espacio.md
    Icono { anchors.verticalCenter: parent.verticalCenter; glifo: op.glifo; visible: op.glifo !== "" }
    Texto { anchors.verticalCenter: parent.verticalCenter; text: op.nombre; font.pixelSize: Estilo.letra.media }
  }
  Texto {
    anchors.right: parent.right; anchors.rightMargin: Estilo.espacio.md
    anchors.verticalCenter: parent.verticalCenter
    text: op.flecha ? "\u{F0142}" : op.detalle
    tono: "tenue"
    font.pixelSize: op.flecha ? Estilo.icono.normal : Estilo.letra.chica
    opacity: op.flecha ? 0.6 : 1
  }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: op.pulsado() }
}
