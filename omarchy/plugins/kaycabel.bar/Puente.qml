import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Puente entre la barra y el panel abierto (wifi, Bluetooth, audio...): rellena
// el hueco con el color del marco y redondea la unión con esquinas cóncavas,
// para que el panel parezca salir del marco (estilo Caelestia). Solo para la
// barra arriba. La tarjeta del panel queda encima (capa Overlay); esto vive en
// la capa Top, sobre las ventanas, y no recibe clics.
Item {
  id: puente

  required property var bar

  readonly property int radio: 20   // igual que las uniones de la barra lateral (estilo Caelestia)
  readonly property int grosorMarco: Style.gapsOut
  readonly property var bordeSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Math.max(1, Style.space(2)))
  readonly property real grosorLinea: Math.max(0, Border.left(bordeSpec))
  readonly property color colorLinea: bordeSpec.color
  readonly property color colorRelleno: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, bar.tonoVidrio !== undefined ? bar.tonoVidrio : 0.48)

  readonly property var tarjeta: bar && bar.puenteCard && bar.activePopout
    && bar.puenteCard.owner === bar.activePopout ? bar.puenteCard : null

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData
      readonly property bool activa: puente.bar.position === "top" && !puente.bar.barHidden
        && !!puente.tarjeta && puente.tarjeta.screen === modelData.name
      visible: activa || dibujo.s > 0.001
      anchors { top: true; left: true; right: true }
      implicitHeight: Math.max(1, dibujo.altoVentana)
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-puente"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      Item {
        id: dibujo
        anchors.fill: parent

        // Última tarjeta vista: se conserva mientras el puente se cierra.
        property real tx: 0
        property real ty: 0
        property real tw: 0
        property real th: 0
        readonly property var t: ventana.activa ? puente.tarjeta : null
        onTChanged: if (t) { tx = t.x; ty = t.y; tw = t.width; th = t.height }
        Behavior on th { enabled: dibujo.s > 0.5; NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

        Behavior on tx { enabled: dibujo.s > 0.5; NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
        Behavior on tw { enabled: dibujo.s > 0.5; NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

        // Progreso de aparición: crece desde el marco al abrir, se recoge al cerrar.
        property real s: ventana.activa ? 1 : 0
        Behavior on s {
          NumberAnimation {
            duration: Style.duration(dibujo.s < (ventana.activa ? 1 : 0) ? 200 : 130)
            easing.type: Easing.Bezier
            easing.bezierCurve: Style.easeOut
          }
        }

        readonly property real yb: puente.bar.barSizeFor(ventana.modelData.name)
        readonly property real anchoP: ventana.width
        readonly property real r: puente.radio * s
        readonly property real c: puente.grosorLinea / 2
        readonly property real xa: tx
        readonly property real xb: tx + tw
        // Hasta dónde llega el relleno: el borde de arriba de la tarjeta (+1 para tapar la unión)
        readonly property real fondo: yb + s * Math.max(0, ty - yb)
        readonly property real fondoForma: Math.max(yb + r, fondo)
        // Si la tarjeta toca el borde derecho de la pantalla, se une al marco de ese lado.
        readonly property bool pegadaDerecha: xb >= anchoP - puente.grosorMarco - 1
        readonly property bool pegadaIzquierda: xa <= puente.grosorMarco + 1
        readonly property real xl: pegadaIzquierda ? 0 : xa
        readonly property real xr: pegadaDerecha ? anchoP : xb
        readonly property real rL: pegadaIzquierda ? 0 : r
        readonly property real rR: pegadaDerecha ? 0 : r
        readonly property real fondoTarjeta: yb + s * Math.max(0, ty + th - yb)
        readonly property real fondoDer: pegadaDerecha ? fondoTarjeta : fondo
        readonly property real fondoIzq: pegadaIzquierda ? fondoTarjeta : fondo
        readonly property real xbIn: pegadaDerecha ? xb : xr
        readonly property real xlIn: pegadaIzquierda ? xa : xl
        readonly property real altoVentana: Math.max(yb + puente.radio + 4, (pegadaDerecha || pegadaIzquierda) ? ty + th + 2 : 0)

        Shape {
          anchors.fill: parent
          opacity: Math.min(1, dibujo.s * 1.6)
          preferredRendererType: Shape.CurveRenderer

          // Relleno
          ShapePath {
            fillColor: puente.colorRelleno
            strokeColor: "transparent"
            strokeWidth: 0
            startX: dibujo.xl - dibujo.rL
            startY: dibujo.yb
            PathLine { x: dibujo.xr + dibujo.rR; y: dibujo.yb }
            PathArc {
              x: dibujo.xr; y: dibujo.yb + dibujo.rR
              radiusX: Math.max(0.01, dibujo.rR); radiusY: Math.max(0.01, dibujo.rR)
              direction: PathArc.Counterclockwise
            }
            // Si la tarjeta está pegada a la orilla, una franja la lleva hasta el borde de la pantalla
            PathLine { x: dibujo.xr; y: dibujo.fondoDer }
            PathLine { x: dibujo.xbIn; y: dibujo.fondoDer }
            PathLine { x: dibujo.xbIn; y: dibujo.fondo }
            PathLine { x: dibujo.xlIn; y: dibujo.fondo }
            PathLine { x: dibujo.xlIn; y: dibujo.fondoIzq }
            PathLine { x: dibujo.xl; y: dibujo.fondoIzq }
            PathLine { x: dibujo.xl; y: dibujo.yb + dibujo.rL }
            PathArc {
              x: dibujo.xl - dibujo.rL; y: dibujo.yb
              radiusX: Math.max(0.01, dibujo.rL); radiusY: Math.max(0.01, dibujo.rL)
              direction: PathArc.Counterclockwise
            }
          }

          // Contorno izquierdo: sigue la curva y baja hasta el borde de la tarjeta
          ShapePath {
            fillColor: "transparent"
            strokeColor: dibujo.pegadaIzquierda || puente.grosorLinea <= 0 ? "transparent" : puente.colorLinea
            strokeWidth: puente.grosorLinea
            capStyle: ShapePath.FlatCap
            startX: dibujo.xa + dibujo.c - dibujo.r
            startY: dibujo.yb + dibujo.c
            PathArc {
              x: dibujo.xa + dibujo.c; y: dibujo.yb + dibujo.c + dibujo.r
              radiusX: dibujo.r; radiusY: dibujo.r
            }
            PathLine { x: dibujo.xa + dibujo.c; y: Math.max(dibujo.yb + dibujo.c + dibujo.r, dibujo.fondo + 1) }
          }

          // Contorno derecho
          ShapePath {
            fillColor: "transparent"
            strokeColor: dibujo.pegadaDerecha || puente.grosorLinea <= 0 ? "transparent" : puente.colorLinea
            strokeWidth: puente.grosorLinea
            capStyle: ShapePath.FlatCap
            startX: dibujo.xb - dibujo.c + dibujo.r
            startY: dibujo.yb + dibujo.c
            PathArc {
              x: dibujo.xb - dibujo.c; y: dibujo.yb + dibujo.c + dibujo.r
              radiusX: dibujo.r; radiusY: dibujo.r
              direction: PathArc.Counterclockwise
            }
            PathLine { x: dibujo.xb - dibujo.c; y: Math.max(dibujo.yb + dibujo.c + dibujo.r, dibujo.fondo + 1) }
          }
        }
      }
    }
  }
}
