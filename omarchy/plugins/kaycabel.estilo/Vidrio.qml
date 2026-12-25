import QtQuick

// Tarjeta/panel de vidrio: sin borde, esquinas redondas, aparece con fundido.
// Ejemplo:  Vidrio { width: 300; height: 120 }
Rectangle {
  id: v
  property bool fundido: true          // aparece suave al crearse
  radius: Estilo.radio.grande
  color: Estilo.vidrio
  border.width: 0
  opacity: fundido ? 0 : 1
  Component.onCompleted: if (fundido) opacity = 1
  Behavior on opacity { NumberAnimation { duration: Estilo.dur(Estilo.normal); easing.type: Estilo.curva } }
}
