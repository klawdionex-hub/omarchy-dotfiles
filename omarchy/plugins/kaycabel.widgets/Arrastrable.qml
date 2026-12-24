import QtQuick
import qs.Commons

// Base de todos los widgets: se arrastra con el mouse, recuerda su posición y
// sabe si está a la vista (seVe = false cuando una ventana lo tapa entero),
// para que cada widget pause sus actualizaciones mientras no se ve.
Item {
  id: arr
  required property var w          // el servicio (Widgets.qml)
  required property string nombre

  readonly property var pos: w.posiciones[nombre] || w.porDefecto[nombre]
  visible: !w.ocultos[nombre]
  readonly property bool seVe: visible && w.cargado && !w.tapado(arr.x, arr.y, arr.width, arr.height, w.ventanas)

  function limiteX(v) { return Math.max(0, Math.min(v, (parent ? parent.width : 9999) - width)) }
  function limiteY(v) { return Math.max(0, Math.min(v, (parent ? parent.height : 9999) - height)) }
  x: limiteX(pos.x)
  y: limiteY(pos.y)

  scale: raton.pressed && raton.drag.active ? 1.03 : 1
  Behavior on scale { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }

  MouseArea {
    id: raton
    anchors.fill: parent
    z: -1
    enabled: !arr.w.bloqueados
    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    drag.target: arr
    drag.minimumX: 0
    drag.minimumY: 0
    drag.maximumX: arr.parent ? arr.parent.width - arr.width : 0
    drag.maximumY: arr.parent ? arr.parent.height - arr.height : 0
    drag.threshold: 4
    onReleased: {
      if (arr.x === arr.pos.x && arr.y === arr.pos.y) return
      arr.w.guardarPosicion(arr.nombre, arr.x, arr.y)
      arr.x = Qt.binding(function() { return arr.limiteX(arr.pos.x) })
      arr.y = Qt.binding(function() { return arr.limiteY(arr.pos.y) })
    }
  }
}
