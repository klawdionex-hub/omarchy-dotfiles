import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Marco estilo Caelestia: una franja del color de los paneles rodea la pantalla
// y se une con la barra; el escritorio queda como un hueco con esquinas
// redondeadas. Vive en la capa de abajo (bajo las ventanas y bajo la barra) y
// no recibe clics. Otras tres ventanas invisibles reservan el grosor del marco
// para que las ventanas no se metan debajo.
Item {
  id: root

  property var shell: null

  // Ajustes
  readonly property int grosor: Style.gapsOut   // ancho del marco a los lados y abajo: igual al margen de los paneles
  readonly property int radio: 14          // redondeo de las esquinas por dentro (px)
  readonly property color colorMarco: Commons.Color.popups.background
  readonly property bool contorno: true    // línea fina clara en el borde interior
  readonly property var bordeSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Math.max(1, Style.space(2)))
  readonly property color colorContorno: bordeSpec.color
  readonly property real grosorContorno: Math.max(0, Border.left(bordeSpec))

  readonly property var barState: shell ? shell.bar : null
  readonly property string posicionBarra: barState ? barState.position : "top"
  readonly property bool barraOculta: barState ? barState.barHidden : false

  function grosorLado(lado, screenName) {
    if (lado === root.posicionBarra && !root.barraOculta && root.barState)
      return root.barState.barSizeFor(screenName)
    return root.grosor
  }

  Variants {
    model: Quickshell.screens

    Item {
      id: porPantalla
      required property var modelData
      readonly property string nombre: modelData ? modelData.name : ""
      readonly property real arriba: root.grosorLado("top", nombre)
      readonly property real abajo: root.grosorLado("bottom", nombre)
      readonly property real izquierda: root.grosorLado("left", nombre)
      readonly property real derecha: root.grosorLado("right", nombre)

      // Dibujo del marco
      PanelWindow {
        id: lienzo
        screen: porPantalla.modelData
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "kaycabel-marco"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        Shape {
          id: forma
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer
          property real huecoX: porPantalla.izquierda
          property real huecoY: porPantalla.arriba
          readonly property real huecoX2: width - porPantalla.derecha
          readonly property real huecoY2: height - porPantalla.abajo
          readonly property real r: Math.max(0, Math.min(root.radio, (huecoX2 - huecoX) / 2, (huecoY2 - huecoY) / 2))

          Behavior on huecoX { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
          Behavior on huecoY { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }

          ShapePath {
            fillColor: root.colorMarco
            strokeColor: "transparent"
            strokeWidth: 0
            fillRule: ShapePath.OddEvenFill
            // Rectángulo exterior (toda la pantalla)
            startX: 0; startY: 0
            PathLine { x: forma.width; y: 0 }
            PathLine { x: forma.width; y: forma.height }
            PathLine { x: 0; y: forma.height }
            PathLine { x: 0; y: 0 }
            // Hueco con esquinas redondeadas
            PathMove { x: forma.huecoX + forma.r; y: forma.huecoY }
            PathLine { x: forma.huecoX2 - forma.r; y: forma.huecoY }
            PathArc { x: forma.huecoX2; y: forma.huecoY + forma.r; radiusX: forma.r; radiusY: forma.r }
            PathLine { x: forma.huecoX2; y: forma.huecoY2 - forma.r }
            PathArc { x: forma.huecoX2 - forma.r; y: forma.huecoY2; radiusX: forma.r; radiusY: forma.r }
            PathLine { x: forma.huecoX + forma.r; y: forma.huecoY2 }
            PathArc { x: forma.huecoX; y: forma.huecoY2 - forma.r; radiusX: forma.r; radiusY: forma.r }
            PathLine { x: forma.huecoX; y: forma.huecoY + forma.r }
            PathArc { x: forma.huecoX + forma.r; y: forma.huecoY; radiusX: forma.r; radiusY: forma.r }
          }
        }

        // Contorno fino en el borde del hueco
        Rectangle {
          visible: root.contorno
          x: forma.huecoX; y: forma.huecoY
          width: forma.huecoX2 - forma.huecoX; height: forma.huecoY2 - forma.huecoY
          radius: forma.r
          color: "transparent"
          antialiasing: true
          border.width: root.grosorContorno
          border.color: root.colorContorno
        }
      }

      // Reservas invisibles para los lados sin barra
      Repeater {
        model: ["left", "right", "bottom", "top"]
        PanelWindow {
          required property string modelData
          readonly property bool activo: !(modelData === root.posicionBarra && !root.barraOculta)
          visible: activo
          screen: porPantalla.modelData
          anchors {
            left: modelData !== "right"
            right: modelData !== "left"
            top: modelData !== "bottom"
            bottom: modelData !== "top"
          }
          implicitWidth: 1
          implicitHeight: 1
          color: "transparent"
          exclusiveZone: root.grosor
          WlrLayershell.namespace: "kaycabel-marco-reserva"
          WlrLayershell.layer: WlrLayer.Bottom
          WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
          mask: Region {}
        }
      }
    }
  }
}
