import QtQuick
import QtQuick.Shapes

// Curva cóncava que une un panel con la barra lateral, como en la barra de
// arriba (Puente.qml): hace que el panel parezca salir de la barra.
// arriba: true = va encima del panel; false = debajo. Se coloca en x = orilla de la barra.
Shape {
  id: u
  property real r: 14
  property bool arriba: true
  property color color: "transparent"
  width: Math.max(0.01, r); height: Math.max(0.01, r)
  preferredRendererType: Shape.CurveRenderer
  ShapePath {
    fillColor: u.color
    strokeColor: "transparent"
    strokeWidth: 0
    startX: 0; startY: u.arriba ? 0 : u.r
    PathArc {
      x: u.r; y: u.arriba ? u.r : 0
      radiusX: Math.max(0.01, u.r); radiusY: Math.max(0.01, u.r)
      direction: u.arriba ? PathArc.Counterclockwise : PathArc.Clockwise
    }
    PathLine { x: 0; y: u.arriba ? u.r : 0 }
    PathLine { x: 0; y: u.arriba ? 0 : u.r }
  }
}
