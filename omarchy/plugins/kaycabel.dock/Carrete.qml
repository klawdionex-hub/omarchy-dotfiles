import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Carrete de apps (2026-12-31, idea de Kay): al tocar la figurita de todas las
// apps, sale una media luna de vidrio encima del dock, de izquierda a derecha.
// Todas las apps forman un círculo en orden alfabético; solo se ven las 8 de
// enfrente: A, B, C, D a la derecha del centro y Z, Y, X, W a la izquierda.
// Gira con la ruedita y las flechas del teclado; el buscador de abajo lo gira
// hasta la primera app que coincide. Al pasar el mouse por una app, su logo se
// ve en grande en el centro. Se cierra al sacar el mouse o al elegir una app.
// Fase 2 (2026-12-31): aura estilo osu!: barritas finas que salen del borde,
// giran despacio y la media luna late con los graves. cava solo corre mientras
// el carrete está abierto; sin música no se ve ninguna barrita.
Item {
  id: root

  property var appLibrary: null
  property var dock: null

  property bool abierto: false
  property var pantalla: null
  // Dónde va: centro (x en la pantalla), altura del borde de arriba del dock
  // contada desde abajo de la pantalla, y ancho del dock (la media luna lo tapa justo).
  property real centroX: 0
  property real alturaBase: 0
  property real anchoDock: 0

  property var apps: []
  property real giroDestino: 0
  property real giro: giroDestino
  Behavior on giro { id: giroAnim; NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: K.Estilo.curva } }
  readonly property int total: apps.length
  readonly property int elegida: total > 0 ? modulo(Math.round(giroDestino), total) : -1
  property int encima: -1
  readonly property int mostrada: encima >= 0 ? encima : elegida
  property string busqueda: ""

  readonly property int visibles: 8
  // Las apps usan todo el arco; las de las puntas se desvanecen al bajar.
  readonly property real arco: 180
  readonly property real paso: arco / visibles
  readonly property int tamIcono: 40
  readonly property real radio: Math.max(240, anchoDock / 2 + 6)
  readonly property real radioIconos: radio - 40

  // Barrido de la media luna al abrir (0 → 1, de izquierda a derecha)
  property real barrido: 0

  function modulo(a, n) { return ((a % n) + n) % n }
  // Lugar de la app i en el carrete: 0 es la primera a la derecha del centro.
  function lugar(i) {
    if (total === 0) return 0
    var p = modulo(i - giro, total)
    return p >= total / 2 ? p - total : p
  }

  function sinAcentos(t) {
    return String(t || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "")
  }

  function nombre(entry) { return root.appLibrary ? root.appLibrary.entryName(entry) : String(entry && entry.name || "") }

  function abrir(pantalla, centroX, alturaBase, anchoDock) {
    if (root.abierto) { root.cerrar(); return }
    root.pantalla = pantalla
    root.centroX = centroX
    root.alturaBase = alturaBase
    root.anchoDock = anchoDock
    if (root.appLibrary) root.appLibrary.refreshIcons()
    var filas = root.appLibrary ? root.appLibrary.sortedEntries("") : []
    root.apps = filas.map(function(f) { return f.entry })
    root.busqueda = ""
    root.encima = -1
    // Empieza en la A, sin girar.
    giroAnim.enabled = false
    root.giroDestino = 0
    giroAnim.enabled = true
    root.barrido = 0
    root.abierto = true
    if (root.dock) root.dock.carreteAbierto = true
    barridoAnim.restart()
  }

  function cerrar() {
    if (!root.abierto) return
    root.abierto = false
    root.encima = -1
    if (root.dock) root.dock.carreteAbierto = false
  }

  function girar(n) {
    if (root.total === 0) return
    root.encima = -1
    root.giroDestino = Math.round(root.giroDestino) + n
  }

  // Gira por el camino más corto hasta dejar la app i al frente.
  function irA(i) {
    if (i < 0 || root.total === 0) return
    var actual = Math.round(root.giroDestino)
    var d = modulo(i - actual, root.total)
    if (d > root.total / 2) d -= root.total
    root.giroDestino = actual + d
  }

  function buscar(texto) {
    root.busqueda = texto
    var q = sinAcentos(texto).trim()
    if (!q) return
    var contiene = -1
    for (var i = 0; i < root.total; i++) {
      var n = sinAcentos(nombre(root.apps[i]))
      if (n.indexOf(q) === 0) { root.irA(i); return }
      if (contiene < 0 && n.indexOf(q) >= 0) contiene = i
    }
    root.irA(contiene)
  }

  function lanzar(i) {
    var entry = root.apps[i]
    if (!entry) return
    root.cerrar()
    if (root.dock) root.dock.launchEntry(entry)
    else if (root.appLibrary) root.appLibrary.launch(entry.id, nombre(entry))
  }

  NumberAnimation {
    id: barridoAnim
    target: root
    property: "barrido"
    from: 0
    to: 1
    duration: K.Estilo.dur(280)
    easing.type: K.Estilo.curva
  }

  // Cerrar solo: al sacar el mouse de la media luna y del dock.
  readonly property bool dentro: (cargador.item && cargador.item.dentro) || (!!root.dock && root.dock.dockHovered)
  onDentroChanged: if (dentro) cierreTimer.stop(); else if (abierto && listo) cierreTimer.restart()
  Timer {
    id: cierreTimer
    interval: K.Estilo.esperaCierre
    onTriggered: if (!root.dentro) root.cerrar()
  }
  // Al abrir, el dock y la media luna tardan un momento en acomodarse bajo el
  // mouse; mientras, no se cierra.
  property bool listo: false
  Timer {
    id: gracia
    interval: 600
    onTriggered: { root.listo = true; if (!root.dentro) cierreTimer.restart() }
  }

  // Cerrado no existe; al cerrar se queda un momento para desvanecerse.
  property bool vivo: false
  onAbiertoChanged: {
    if (abierto) { salida.stop(); vivo = true; listo = false; cierreTimer.stop(); gracia.restart() }
    else { gracia.stop(); cierreTimer.stop(); salida.restart() }
  }
  Timer { id: salida; interval: K.Estilo.dur(140) + 20; onTriggered: root.vivo = false }

  // ---------- Música (cava) ----------
  readonly property int bandas: 32
  property var niveles: []
  property real fase: 0
  readonly property real graves: niveles.length > 2 ? (niveles[0] + niveles[1] + niveles[2]) / 3 : 0
  readonly property int barras: 120      // barritas en la media luna
  readonly property int vueltas: 3       // el espectro se repite 3 veces a lo largo del arco
  readonly property real largoAura: 150  // largo máximo de una barrita
  function nivelBarra(i) {
    if (niveles.length === 0) return 0
    var tramo = barras / vueltas
    var idx = Math.floor(((i + fase) % tramo) / tramo * bandas)
    return niveles[Math.min(bandas - 1, Math.max(0, idx))] || 0
  }
  onVivoChanged: if (!vivo) { niveles = []; fase = 0 }

  Process {
    id: cava
    running: root.vivo
    command: ["cava", "-p", decodeURIComponent(String(Qt.resolvedUrl("cava-carrete.conf")).replace("file://", ""))]
    stdout: SplitParser {
      onRead: function(linea) {
        var partes = linea.split(";")
        var n = []
        for (var i = 0; i < root.bandas && i < partes.length; i++) n.push(Math.min(1, (parseInt(partes[i]) || 0) / 1000))
        root.niveles = n
        root.fase = (root.fase + 0.1) % root.barras
      }
    }
  }

  Loader {
    id: cargador
    active: root.vivo
    sourceComponent: ventanaComp
  }

  Component {
    id: ventanaComp

    PanelWindow {
      id: ventana
      screen: root.pantalla
      color: "transparent"
      WlrLayershell.namespace: "kaycabel-carrete"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: root.abierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore
      exclusiveZone: 0
      anchors { bottom: true; left: true; right: true }
      // Cabe la media luna y el aura de barritas encima.
      implicitHeight: Math.ceil(root.alturaBase + root.radio + root.largoAura + 12)

      readonly property bool dentro: zona.dentro

      // Solo la media luna recibe el mouse; el dock de abajo sigue igual.
      mask: Region { item: root.abierto ? disco : null }

      Item {
        id: disco
        x: root.centroX - root.radio
        y: ventana.height - root.alturaBase - root.radio
        width: root.radio * 2
        height: root.radio
        // Centro del círculo: a la mitad del borde de abajo (encima del dock).
        readonly property real cx: width / 2
        readonly property real cy: height

        opacity: root.abierto ? 1 : 0
        scale: root.abierto ? 1 : 0.97
        transformOrigin: Item.Bottom
        Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(root.abierto ? 180 : 130); easing.type: K.Estilo.curva } }
        Behavior on scale { NumberAnimation { duration: K.Estilo.dur(root.abierto ? 180 : 130); easing.type: K.Estilo.curva } }

        // Aura estilo osu!: barritas finas que salen del borde con la música.
        Repeater {
          model: root.barras
          delegate: Item {
            id: rayo
            required property int index
            readonly property real v: root.nivelBarra(index)
            readonly property real fr: index / (root.barras - 1)
            // Aparecen con el barrido de apertura, de izquierda a derecha
            visible: v > 0.04 && root.barrido * 1.02 >= fr
            x: disco.cx
            y: disco.cy
            width: 0
            height: 0
            transformOrigin: Item.TopLeft
            rotation: 180 + fr * 180
            Rectangle {
              x: root.radio * capa.scale + 2
              y: -height / 2
              width: rayo.v * root.largoAura
              height: Math.max(1.5, Math.PI * root.radio / root.barras * 0.7)
              // Del mismo vidrio que la media luna (se ve en fondos claros y oscuros), con un filo claro.
              color: Qt.rgba(K.Estilo.fondoTema.r, K.Estilo.fondoTema.g, K.Estilo.fondoTema.b, Math.min(0.62, 0.25 + rayo.v * 0.6))
              border.width: 0.5
              border.color: Qt.rgba(1, 1, 1, Math.min(0.25, rayo.v * 0.4))
              antialiasing: true
            }
          }
        }

        // La media luna late un poquito con los graves.
        Item {
          id: capa
          anchors.fill: parent
          transformOrigin: Item.Bottom
          scale: 1 + root.graves * 0.035

        // Vidrio: el mismo de la barra lateral (fondo del tema al 48 %, Hyprland lo difumina).
        Shape {
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer
          ShapePath {
            id: luna
            readonly property real fi: Math.min(179.9, Math.max(0.1, root.barrido * 180)) * Math.PI / 180
            fillColor: K.Estilo.vidrio
            strokeColor: "transparent"
            strokeWidth: 0
            startX: disco.cx; startY: disco.cy
            PathLine { x: 0; y: disco.cy }
            PathArc {
              x: disco.cx - root.radio * Math.cos(luna.fi)
              y: disco.cy - root.radio * Math.sin(luna.fi)
              radiusX: root.radio; radiusY: root.radio
              direction: PathArc.Clockwise
            }
            PathLine { x: disco.cx; y: disco.cy }
          }
        }

        // Brillo suave arriba, como burbuja
        Shape {
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer
          opacity: root.barrido
          ShapePath {
            strokeColor: Qt.rgba(1, 1, 1, 0.08)
            strokeWidth: 1.5
            fillColor: "transparent"
            startX: 2; startY: disco.cy
            PathArc {
              x: disco.width - 2; y: disco.cy
              radiusX: root.radio - 2; radiusY: root.radio - 2
              direction: PathArc.Clockwise
            }
          }
        }
        }

        // El mouse: dentro solo si está sobre la media luna (no en las esquinas).
        MouseArea {
          id: zona
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton
          property real acumulado: 0
          readonly property bool dentro: containsMouse && Math.hypot(mouseX - disco.cx, mouseY - disco.cy) <= root.radio
          onClicked: function(ev) {
            if (Math.hypot(ev.x - disco.cx, ev.y - disco.cy) > root.radio) root.cerrar()
          }
          onWheel: function(ev) {
            var d = ev.angleDelta.y !== 0 ? ev.angleDelta.y : -ev.angleDelta.x
            acumulado += d
            while (acumulado <= -120) { acumulado += 120; root.girar(1) }
            while (acumulado >= 120) { acumulado -= 120; root.girar(-1) }
          }
        }

        // Las apps sobre el arco
        Repeater {
          model: root.apps

          delegate: Item {
            id: celda
            required property var modelData
            required property int index
            readonly property real p: root.lugar(index)
            readonly property real angulo: (p + 0.5) * root.paso          // desde arriba, + a la derecha
            readonly property real rad: angulo * Math.PI / 180
            readonly property bool frente: index === root.elegida
            readonly property bool sobre: mouse.containsMouse
            // Se desvanecen al salir por las puntas, y aparecen con el barrido.
            readonly property real borde: Math.max(0, Math.min(1, (root.arco / 2 + root.paso - Math.abs(angulo)) / root.paso))
            readonly property real llegada: Math.max(0, Math.min(1, (root.barrido * 180 - (angulo + 90)) / 30 + 1))

            visible: borde > 0.01 && total > 0
            opacity: borde * llegada
            width: root.tamIcono + 16
            height: width
            x: disco.cx + root.radioIconos * Math.sin(rad) - width / 2
            y: disco.cy - root.radioIconos * Math.cos(rad) - height / 2
            readonly property int total: root.total

            Rectangle {
              anchors.fill: parent
              radius: width / 2
              color: celda.sobre ? K.Estilo.rellenoHover : celda.frente ? K.Estilo.rellenoSuave : "transparent"
              Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
            }

            Image {
              anchors.centerIn: parent
              width: root.tamIcono
              height: root.tamIcono
              source: root.appLibrary && celda.modelData ? root.appLibrary.iconSource(celda.modelData.icon) : ""
              sourceSize: Qt.size(root.tamIcono * 2, root.tamIcono * 2)
              fillMode: Image.PreserveAspectFit
              asynchronous: true
              smooth: true
              mipmap: true
              scale: celda.sobre ? 1.15 : celda.frente ? 1.05 : 1
              Behavior on scale { NumberAnimation { duration: K.Estilo.dur(K.Estilo.rapida); easing.type: K.Estilo.curva } }
            }

            MouseArea {
              id: mouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onContainsMouseChanged: {
                if (containsMouse) root.encima = celda.index
                else if (root.encima === celda.index) root.encima = -1
              }
              onClicked: root.lanzar(celda.index)
              // La ruedita sigue girando aunque esté sobre una app
              onWheel: function(ev) { ev.accepted = false }
            }
          }
        }

        // Centro: el logo en grande y su nombre
        Item {
          id: centro
          readonly property var entry: root.mostrada >= 0 ? root.apps[root.mostrada] : null
          width: 220
          height: 120
          x: disco.cx - width / 2
          y: disco.cy - root.radioIconos + 34
          opacity: root.barrido

          Image {
            id: grande
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: 64
            height: 64
            source: root.appLibrary && centro.entry ? root.appLibrary.iconSource(centro.entry.icon) : ""
            sourceSize: Qt.size(128, 128)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            mipmap: true
          }

          K.Texto {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: grande.bottom
            anchors.topMargin: K.Estilo.espacio.sm
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: centro.entry ? root.nombre(centro.entry) : ""
            font.pixelSize: K.Estilo.letra.titulo
          }
        }

        // Buscador, abajo, justo encima del dock
        Rectangle {
          id: buscador
          width: Math.min(220, root.radioIconos * 1.2)
          height: 34
          radius: height / 2
          x: disco.cx - width / 2
          y: disco.cy - height - K.Estilo.espacio.md
          color: entrada.activeFocus ? K.Estilo.rellenoFuerte : K.Estilo.rellenoSuave
          opacity: root.barrido
          Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }

          K.Icono {
            x: 13
            anchors.verticalCenter: parent.verticalCenter
            glifo: "\u{F0349}"
            tono: "tenue"
            font.pixelSize: K.Estilo.icono.chico
          }

          TextInput {
            id: entrada
            x: 36
            width: parent.width - 50
            anchors.verticalCenter: parent.verticalCenter
            color: K.Estilo.texto
            font.family: K.Estilo.fuente
            font.pixelSize: K.Estilo.letra.media
            clip: true
            focus: true
            onTextChanged: root.buscar(text)
            Component.onCompleted: forceActiveFocus()

            K.Texto {
              visible: entrada.text === ""
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: "Buscar app…"
              tono: "tenue"
            }

            Keys.onPressed: function(ev) {
              if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Down) { root.girar(1); ev.accepted = true }
              else if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Up) { root.girar(-1); ev.accepted = true }
              else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { root.lanzar(root.mostrada); ev.accepted = true }
              else if (ev.key === Qt.Key_Escape) { root.cerrar(); ev.accepted = true }
            }
          }
        }
      }
    }
  }
}
