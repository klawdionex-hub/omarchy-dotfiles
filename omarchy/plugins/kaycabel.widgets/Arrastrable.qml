import QtQuick
import qs.Commons
import "../kaycabel.estilo" as K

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

  // Zona libre: no se meten bajo la barra de arriba (26 px), la lateral
  // izquierda (34 px), el panel de volumen de la derecha ni el dock de abajo.
  readonly property int margenIzq: 40
  readonly property int margenArriba: 34
  readonly property int margenDer: 74
  readonly property int margenAbajo: 80
  readonly property real maxX: Math.max(margenIzq, (parent ? parent.width : 9999) - width - margenDer)
  readonly property real maxY: Math.max(margenArriba, (parent ? parent.height : 9999) - height - margenAbajo)
  function limiteX(v) { return Math.max(margenIzq, Math.min(v, maxX)) }
  function limiteY(v) { return Math.max(margenArriba, Math.min(v, maxY)) }
  x: limiteX(pos.x)
  y: limiteY(pos.y)

  scale: raton.pressed && raton.drag.active ? 1.03 : 1
  Behavior on scale { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }

  MouseArea {
    id: raton
    anchors.fill: parent
    z: -1
    enabled: !arr.w.bloqueados
    cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    drag.target: arr
    drag.minimumX: arr.margenIzq
    drag.minimumY: arr.margenArriba
    drag.maximumX: arr.maxX
    drag.maximumY: arr.maxY
    drag.threshold: 4
    onReleased: {
      if (arr.x === arr.pos.x && arr.y === arr.pos.y) return
      arr.w.guardarPosicion(arr.nombre, arr.x, arr.y)
      arr.x = Qt.binding(function() { return arr.limiteX(arr.pos.x) })
      arr.y = Qt.binding(function() { return arr.limiteY(arr.pos.y) })
    }
  }
}
