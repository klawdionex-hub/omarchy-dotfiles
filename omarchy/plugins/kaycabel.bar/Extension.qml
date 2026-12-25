import QtQuick
import QtQuick.Shapes

// Panel que sale de la barra lateral como una extensión suya (estilo Caelestia):
// una sola forma con el panel y las curvas cóncavas que lo unen a la barra,
// sin costuras. La usan VistaApp, VistaAjuste y Bandeja.
//
// Geometría (en coordenadas de la ventana): la barra termina en x = orilla;
// el panel va de (orilla, arriba) a (orilla + ancho, arriba + alto).
// Para animar como Caelestia se cambian ancho/alto/arriba: sale como una
// "pancita" chica a la altura del icono y crece; al cerrar, lo inverso.
Shape {
  id: ext
  property real orilla: 0
  property real arriba: 0
  property real ancho: 0
  property real alto: 0
  property real curva: 20          // radio de las curvas cóncavas de la unión
  property real esquina: 22        // radio de las esquinas del lado de afuera
  property color color: "transparent"

  readonly property real a: Math.max(0.5, ancho)
  readonly property real h: Math.max(1, alto)
  readonly property real rc: Math.max(0.01, Math.min(curva, a * 1.2, h))
  readonly property real re: Math.max(0.01, Math.min(esquina, a / 2, h / 2))
  readonly property real x1: orilla + a
  readonly property real y1: arriba + h

  anchors.fill: parent
  visible: ancho > 0.4
  preferredRendererType: Shape.CurveRenderer
  ShapePath {
    fillColor: ext.color
    strokeColor: "transparent"
    strokeWidth: 0
    // Desde la barra, arriba de la unión
    startX: ext.orilla
    startY: ext.arriba - ext.rc
    PathArc { x: ext.orilla + ext.rc; y: ext.arriba; radiusX: ext.rc; radiusY: ext.rc; direction: PathArc.Counterclockwise }
    PathLine { x: Math.max(ext.orilla + ext.rc, ext.x1 - ext.re); y: ext.arriba }
    PathArc { x: ext.x1; y: ext.arriba + ext.re; radiusX: ext.re; radiusY: ext.re }
    PathLine { x: ext.x1; y: ext.y1 - ext.re }
    PathArc { x: Math.max(ext.orilla + ext.rc, ext.x1 - ext.re); y: ext.y1; radiusX: ext.re; radiusY: ext.re }
    PathLine { x: ext.orilla + ext.rc; y: ext.y1 }
    PathArc { x: ext.orilla; y: ext.y1 + ext.rc; radiusX: ext.rc; radiusY: ext.rc; direction: PathArc.Counterclockwise }
    PathLine { x: ext.orilla; y: ext.arriba - ext.rc }
  }
}
