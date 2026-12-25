import QtQuick

// Pastilla para filtros/opciones; la activa va en gris claro con texto oscuro.
// Ejemplo:  Chip { nombre: "Anime"; activo: tipo === "anime"; onPulsado: tipo = "anime" }
Rectangle {
  id: ch
  property string nombre: ""
  property bool activo: false
  signal pulsado()
  width: t.implicitWidth + 24
  height: 28
  radius: height / 2
  color: activo ? Estilo.activo : (area.containsMouse ? Estilo.rellenoFuerte : Estilo.rellenoSuave)
  Behavior on color { ColorAnimation { duration: Estilo.dur(Estilo.rapida) } }
  Texto { id: t; anchors.centerIn: parent; text: ch.nombre; color: ch.activo ? Estilo.sobreActivo : Estilo.texto }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ch.pulsado() }
}
