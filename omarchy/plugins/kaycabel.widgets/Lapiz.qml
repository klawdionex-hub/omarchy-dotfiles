import QtQuick
import qs.Commons
import "../kaycabel.estilo" as K

// Lapicito para cambiar una imagen: invisible hasta pasar el mouse por la imagen.
Item {
  id: l
  property bool mostrar: false
  signal pulsado()
  width: 26; height: 26
  z: 10
  opacity: l.mostrar || area.containsMouse ? 1 : 0
  visible: opacity > 0.01
  Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: Qt.rgba(0, 0, 0, area.containsMouse ? 0.6 : 0.42)
  }
  Text {
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: "\u{F03EB}"
    color: K.Estilo.activo
    font.family: Style.font.family
    font.pixelSize: 14
  }
  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: l.pulsado()
  }
}
