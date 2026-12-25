import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Volumen y brillo estilo Caelestia: al llevar el mouse a la orilla derecha
// (a media altura) sale un panel de vidrio con dos barras verticales. Se queda
// mientras el mouse está encima y se recoge al salir. Rueda del mouse o
// arrastrar para cambiar el valor; clic en el ícono de volumen = silenciar.
Item {
  id: root

  property var shell: null

  // Ajustes
  readonly property int anchoBarra: 34
  readonly property int altoBarra: 118
  readonly property int relleno: 12
  readonly property int separacion: 14
  readonly property int radio: 20
  readonly property real tono: 0.48
  readonly property real zonaAlto: 0.36        // parte de la orilla (centrada) que lo abre
  readonly property color colorRelleno: K.Estilo.barraLlena  // gris claro
  readonly property color colorPista: K.Estilo.rellenoHover

  readonly property real anchoPanel: anchoBarra + relleno * 2
  readonly property real altoPanel: altoBarra * 2 + separacion + relleno * 2

  // ---- Volumen ----
  readonly property var sink: Pipewire.defaultAudioSink
  PwObjectTracker { objects: root.sink ? [root.sink] : [] }
  readonly property real volumen: sink && sink.audio ? Math.min(1, sink.audio.volume) : 0
  readonly property bool silencio: sink && sink.audio ? sink.audio.muted : false
  function ponerVolumen(v) {
    if (!root.sink || !root.sink.audio) return
    root.sink.audio.muted = false
    root.sink.audio.volume = Math.max(0, Math.min(1, v))
  }

  // ---- Brillo ----
  property real brillo: 0.5
  Process {
    id: leerBrillo
    command: ["brightnessctl", "-m"]
    stdout: StdioCollector {
      onStreamFinished: {
        var partes = String(text).split("\n")[0].split(",")
        var pct = parseInt(String(partes[3] || "").replace("%", ""))
        if (!isNaN(pct)) root.brillo = pct / 100
      }
    }
  }
  property int brilloPendiente: -1
  Timer {
    id: aplicarBrillo
    interval: 50
    onTriggered: {
      if (root.brilloPendiente < 0) return
      Quickshell.execDetached(["brightnessctl", "-q", "set", Math.max(1, root.brilloPendiente) + "%"])
      root.brilloPendiente = -1
    }
  }
  function ponerBrillo(v) {
    root.brillo = Math.max(0.01, Math.min(1, v))
    root.brilloPendiente = Math.round(root.brillo * 100)
    if (!aplicarBrillo.running) aplicarBrillo.start()
  }

  // ---- Abrir / cerrar ----
  property bool abierto: false
  onAbiertoChanged: if (abierto) leerBrillo.running = true
  Timer { id: cerrar; interval: 350; onTriggered: root.abierto = false }
  function revisarCierre(dentro) {
    if (dentro) { cerrar.stop(); root.abierto = true }
    else if (!arrastrando) cerrar.restart()
  }
  // La orilla solo abre si el mouse se queda quieto ahí un momento
  // (así no estorba a la barra de desplazamiento de las ventanas).
  Timer { id: espera; interval: 300; onTriggered: root.revisarCierre(true) }
  function tocarOrilla(dentro) {
    if (dentro) { if (!root.abierto) espera.restart(); else cerrar.stop() }
    else { espera.stop(); if (root.abierto) root.revisarCierre(false) }
  }
  property bool arrastrando: false
  onArrastrandoChanged: if (!arrastrando) cerrar.restart()

  property real s: abierto ? 1 : 0
  Behavior on s {
    NumberAnimation {
      duration: Style.duration(root.abierto ? 480 : 400)
      easing.type: Easing.Bezier
      easing.bezierCurve: root.abierto ? [0.05, 0.7, 0.1, 1.0, 1.0, 1.0] : [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
    }
  }

  Variants {
    model: Quickshell.screens

    Item {
      id: pantalla
      required property var modelData

      // Zona caliente: tira de 2 px en la orilla derecha, a media altura
      PanelWindow {
        screen: pantalla.modelData
        anchors { right: true }
        implicitWidth: 2
        implicitHeight: Math.round(pantalla.modelData.height * root.zonaAlto)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "kaycabel-deslizadores-zona"
        // Capa Top: las ventanas en pantalla completa la tapan (juegos, videos)
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        HoverHandler {
          onHoveredChanged: root.tocarOrilla(hovered)
        }
      }

      // Panel
      PanelWindow {
        id: ventana
        screen: pantalla.modelData
        visible: root.abierto || root.s > 0.001
        anchors { right: true }
        implicitWidth: root.anchoPanel + 2
        implicitHeight: root.altoPanel + root.radio * 2
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "kaycabel-deslizadores"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region { item: root.abierto ? zonaPanel : null }

        Item {
          id: zonaPanel
          x: forma.x0; y: forma.y0
          width: root.anchoPanel; height: root.altoPanel
          HoverHandler { onHoveredChanged: root.revisarCierre(hovered) }
        }

        Item {
          id: forma
          anchors.fill: parent
          readonly property real x0: ventana.width - root.anchoPanel * root.s
          readonly property real y0: root.radio
          readonly property real y1: y0 + root.altoPanel
          readonly property real r: root.radio
          readonly property real rc: Math.max(0.01, root.radio * root.s)
          readonly property real der: ventana.width

          Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: root.s > 0.001 ? 1 : 0
            ShapePath {
              fillColor: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, root.tono)
              strokeColor: "transparent"
              strokeWidth: 0
              startX: forma.der
              startY: forma.y0 - forma.rc
              PathArc { x: forma.der - forma.rc; y: forma.y0; radiusX: forma.rc; radiusY: forma.rc }
              PathLine { x: forma.x0 + forma.r; y: forma.y0 }
              PathArc { x: forma.x0; y: forma.y0 + forma.r; radiusX: forma.r; radiusY: forma.r; direction: PathArc.Counterclockwise }
              PathLine { x: forma.x0; y: forma.y1 - forma.r }
              PathArc { x: forma.x0 + forma.r; y: forma.y1; radiusX: forma.r; radiusY: forma.r; direction: PathArc.Counterclockwise }
              PathLine { x: forma.der - forma.rc; y: forma.y1 }
              PathArc { x: forma.der; y: forma.y1 + forma.rc; radiusX: forma.rc; radiusY: forma.rc }
              PathLine { x: forma.der; y: forma.y0 - forma.rc }
            }
          }

          Column {
            x: forma.x0 + root.relleno
            y: forma.y0 + root.relleno
            spacing: root.separacion
            opacity: Math.max(0, (root.s - 0.55) / 0.45)

            Barra {
              valor: root.silencio ? 0 : root.volumen
              icono: root.silencio || root.volumen <= 0.001 ? "\u{F0581}" : "\u{F057E}"
              onCambiar: function(v) { root.ponerVolumen(v) }
              onClicIcono: if (root.sink && root.sink.audio) root.sink.audio.muted = !root.sink.audio.muted
            }
            Barra {
              valor: root.brillo
              icono: "\u{F00DF}"
              onCambiar: function(v) { root.ponerBrillo(v) }
            }
          }
        }
      }
    }
  }

  // Barra vertical con perilla redonda e ícono, como la de Caelestia
  component Barra: Item {
    id: barra
    property real valor: 0
    property string icono: ""
    signal cambiar(real v)
    signal clicIcono()
    width: root.anchoBarra
    height: root.altoBarra

    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: root.colorPista
    }
    Rectangle {
      id: lleno
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
      height: Math.max(width, barra.height * barra.valor)
      radius: width / 2
      color: root.colorRelleno
      Behavior on height { enabled: !arrastre.pressed; NumberAnimation { duration: K.Estilo.dur(K.Estilo.rapida); easing.type: K.Estilo.curva } }
    }
    Rectangle {
      id: perilla
      width: barra.width - 6
      height: width
      radius: width / 2
      anchors.horizontalCenter: parent.horizontalCenter
      y: lleno.y + 3
      color: Qt.rgba(0.08, 0.08, 0.08, 0.85)
      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: barra.icono
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: 15
      }
    }
    MouseArea {
      id: arrastre
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      property real inicioY: 0
      property bool movio: false
      function valorEn(y) { return 1 - Math.max(0, Math.min(barra.height, y)) / barra.height }
      onPressed: function(m) { inicioY = m.y; movio = false; root.arrastrando = true }
      onPositionChanged: function(m) {
        if (!pressed) return
        if (Math.abs(m.y - inicioY) > 3) movio = true
        if (movio) barra.cambiar(valorEn(m.y))
      }
      onReleased: function(m) {
        root.arrastrando = false
        if (movio) return
        // Clic sin arrastrar: en la perilla = acción del ícono; en otro lado = saltar ahí
        if (m.y >= perilla.y && m.y <= perilla.y + perilla.height) barra.clicIcono()
        else barra.cambiar(valorEn(m.y))
      }
      onWheel: function(w) {
        barra.cambiar(barra.valor + (w.angleDelta.y > 0 ? 0.05 : -0.05))
      }
    }
  }
}
