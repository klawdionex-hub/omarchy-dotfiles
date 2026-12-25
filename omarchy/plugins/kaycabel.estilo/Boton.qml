import QtQuick

// Botón redondo de ícono, invisible hasta pasar el mouse (solo se ve el ícono).
// Ejemplo:  Boton { glifo: "\u{F0156}"; onPulsado: cerrar() }
Item {
  id: b
  property string glifo: ""
  property string ayuda: ""
  property int tam: 32
  property int tamIcono: Math.round(tam * 0.47)
  property bool lleno: false           // fondo gris claro (acción principal)
  signal pulsado()
  width: tam; height: tam
  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: b.lleno ? Estilo.activo : (area.pressed ? Estilo.rellenoFuerte : (area.containsMouse ? Estilo.rellenoHover : "transparent"))
    Behavior on color { ColorAnimation { duration: Estilo.dur(Estilo.rapida) } }
  }
  Icono { anchors.centerIn: parent; glifo: b.glifo; font.pixelSize: b.tamIcono; color: b.lleno ? Estilo.sobreActivo : Estilo.texto }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
}
