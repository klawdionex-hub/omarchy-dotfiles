import QtQuick
import qs.Commons as Commons

// Fondo de vidrio de las tarjetas (mismo tono que el tablero)
Rectangle {
  anchors.fill: parent
  radius: 20
  color: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, 0.48)
}
