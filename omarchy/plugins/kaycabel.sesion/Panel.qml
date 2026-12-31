import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Panel de sesión estilo Caelestia: sale de la orilla derecha de la pantalla,
// de vidrio (Hyprland difumina la capa "kaycabel-sesion"), sin contorno, con
// curvas cóncavas donde se une con la orilla. Se abre con el botón físico de
// encendido. Flechas para moverse, Enter para elegir, Esc o clic fuera para cerrar.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false

  // Ajustes
  readonly property int boton: 56
  readonly property int relleno: 12
  readonly property int separacion: 12
  readonly property int radio: 22
  readonly property real tono: 0.48
  readonly property color acento: Qt.rgba(1, 1, 1, 0.28)   // gris claro del botón elegido

  readonly property var acciones: [
    { icono: "\u{F0343}", nombre: "Cerrar sesión", cmd: ["omarchy", "system", "logout"] },
    { icono: "\u{F0425}", nombre: "Apagar", cmd: ["omarchy", "system", "shutdown"] },
    { imagen: true },
    { icono: "\u{F04B2}", nombre: "Suspender", cmd: ["systemctl", "suspend"] },
    { icono: "\u{F0709}", nombre: "Reiniciar", cmd: ["omarchy", "system", "reboot"] }
  ]
  property int elegido: 0

  Imagenes { id: imagenes }

  function open(payloadJson) {
    root.elegido = 0
    root.opened = true
  }
  function close() { root.opened = false }
  function dismiss() {
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "kaycabel.sesion")
    else close()
  }
  function ejecutar(i) {
    var a = root.acciones[i]
    if (!a || !a.cmd) return
    root.dismiss()
    Quickshell.execDetached(a.cmd)
  }
  function mover(paso) {
    var i = root.elegido
    do { i = (i + paso + root.acciones.length) % root.acciones.length } while (!root.acciones[i].cmd)
    root.elegido = i
  }

  // 0 = escondido en la orilla, 1 = afuera
  property real s: opened ? 1 : 0
  Behavior on s {
    NumberAnimation {
      duration: Style.duration(root.opened ? 480 : 400)
      easing.type: Easing.Bezier
      easing.bezierCurve: root.opened ? [0.05, 0.7, 0.1, 1.0, 1.0, 1.0] : [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
    }
  }

  PanelWindow {
    id: ventana
    visible: root.opened || root.s > 0.001
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "kaycabel-sesion"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Clic fuera del panel: cerrar
    MouseArea {
      anchors.fill: parent
      enabled: root.opened
      onClicked: root.dismiss()
    }

    Item {
      id: teclas
      focus: true
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) { root.dismiss(); event.accepted = true }
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || event.key === Qt.Key_J) { root.mover(1); event.accepted = true }
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || event.key === Qt.Key_K) { root.mover(-1); event.accepted = true }
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) { root.ejecutar(root.elegido); event.accepted = true }
      }
    }
    onVisibleChanged: if (visible) Qt.callLater(function() { teclas.forceActiveFocus() })

    // Forma de vidrio: rectángulo con esquinas izquierdas redondeadas y curvas
    // cóncavas arriba y abajo a la derecha, donde se une con la orilla.
    Item {
      id: forma
      readonly property real ancho: root.boton + root.relleno * 2
      readonly property real alto: columna.implicitHeight + root.relleno * 2
      readonly property real r: root.radio
      readonly property real x0: ventana.width - ancho * root.s
      readonly property real y0: (ventana.height - alto) / 2
      readonly property real y1: y0 + alto
      readonly property real rc: root.radio * root.s   // curva cóncava
      readonly property real derecha: ventana.width
      anchors.fill: parent

      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: root.s > 0.001 ? 1 : 0
        ShapePath {
          fillColor: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, root.tono)
          strokeColor: "transparent"
          strokeWidth: 0
          startX: forma.derecha
          startY: forma.y0 - forma.rc
          // curva cóncava de arriba
          PathArc { x: forma.derecha - Math.max(0.01, forma.rc); y: forma.y0; radiusX: Math.max(0.01, forma.rc); radiusY: Math.max(0.01, forma.rc) }
          PathLine { x: forma.x0 + forma.r; y: forma.y0 }
          PathArc { x: forma.x0; y: forma.y0 + forma.r; radiusX: forma.r; radiusY: forma.r; direction: PathArc.Counterclockwise }
          PathLine { x: forma.x0; y: forma.y1 - forma.r }
          PathArc { x: forma.x0 + forma.r; y: forma.y1; radiusX: forma.r; radiusY: forma.r; direction: PathArc.Counterclockwise }
          PathLine { x: forma.derecha - Math.max(0.01, forma.rc); y: forma.y1 }
          // curva cóncava de abajo
          PathArc { x: forma.derecha; y: forma.y1 + forma.rc; radiusX: Math.max(0.01, forma.rc); radiusY: Math.max(0.01, forma.rc) }
          PathLine { x: forma.derecha; y: forma.y0 - forma.rc }
        }
      }

      // Bloquea los clics dentro del panel (no cierran)
      MouseArea {
        x: forma.x0; y: forma.y0
        width: forma.ancho; height: forma.alto
        enabled: root.opened
      }

      Column {
        id: columna
        x: forma.x0 + root.relleno
        y: forma.y0 + root.relleno
        spacing: root.separacion
        opacity: Math.max(0, (root.s - 0.55) / 0.45)

        Repeater {
          model: root.acciones.length
          Item {
            id: celda
            required property int index
            readonly property var accion: root.acciones[index]
            readonly property bool activo: root.elegido === index
            width: root.boton
            height: root.boton

            // Botón
            Rectangle {
              visible: !celda.accion.imagen
              anchors.fill: parent
              radius: area.pressed ? 12 : (celda.activo ? 28 : 18)
              color: celda.activo ? root.acento : (area.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.08))
              Behavior on radius { NumberAnimation { duration: Style.duration(180); easing.type: K.Estilo.curva } }
              Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.normal) } }

              Text {
                anchors.centerIn: parent
                textFormat: Text.PlainText
                text: celda.accion.icono || ""
                color: Commons.Color.popups.text
                font.family: Style.font.family
                font.pixelSize: 24
              }
              MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.elegido = celda.index
                onClicked: root.ejecutar(celda.index)
              }
            }

            // Imagen decorativa (como el gif de Caelestia)
            Item {
              visible: !!celda.accion.imagen
              anchors.fill: parent
              HoverHandler { id: sobreFoto }
              // Se crea una imagen nueva en cada cambio: si se reutiliza, el GIF nuevo se queda quieto
              Repeater {
                model: [imagenes.ruta("sesion", Qt.resolvedUrl("imagen.jpg")).toString()]
                AnimatedImage {
                  // Solo se anima mientras se ve (oculto no gasta procesador)
                  property bool debe: (root.opened || root.s > 0.001)
                  onDebeChanged: playing = debe && frameCount > 1
                  required property string modelData
                  anchors.fill: parent
                  source: modelData
                  fillMode: Image.PreserveAspectCrop
                  asynchronous: true
                  playing: debe
                  // Si antes hubo una foto fija, Qt apaga la animación y no la vuelve a prender
                  onFrameCountChanged: if (frameCount > 1 && debe) playing = true
                  K.Reanimador { activo: parent.debe }
                  onPlayingChanged: if (!playing && frameCount > 1 && debe) playing = true
                  // La máscara va como efecto de la propia imagen: así el GIF sigue moviéndose
                  layer.enabled: true
                  layer.effect: MultiEffect { maskEnabled: true; maskSource: mascara }
                }
              }
              Rectangle {
                id: mascara
                anchors.fill: parent
                radius: 18
                visible: false
                layer.enabled: true
              }
              Lapiz {
                anchors { right: parent.right; top: parent.top; margins: -6 }
                mostrar: sobreFoto.hovered
                onPulsado: { root.close(); imagenes.cambiar("sesion", "Panel de apagado") }
              }
            }
          }
        }
      }
    }
  }
}
