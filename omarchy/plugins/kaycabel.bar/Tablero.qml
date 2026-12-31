import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Tablero estilo Caelestia. En el centro de la barra de arriba hay cuatro zonas
// invisibles (Tablero, Música, Rendimiento, Escritorios). Al dejar el mouse en
// una, baja de la barra un panel de vidrio en esa pestaña; moviéndose por las
// zonas o por las pestañas del panel se cambia de una a otra sin cerrarlo. Se
// recoge al sacar el mouse de la barra y del panel.
Item {
  id: tablero

  required property var bar

  // ---- Ajustes ----
  readonly property int anchoPanel: 780
  readonly property int altoPanel: 300
  readonly property int radio: 20
  readonly property real tono: bar.tonoVidrio !== undefined ? bar.tonoVidrio : 0.48
  readonly property color rojo: K.Estilo.activo   // acento (antes rojo, ahora gris claro)
  readonly property color rojoSuave: Qt.rgba(1, 1, 1, 0.28)
  readonly property color tarjeta: K.Estilo.rellenoSuave
  readonly property color texto: Commons.Color.foreground
  readonly property color textoTenue: Qt.rgba(texto.r, texto.g, texto.b, 0.6)
  readonly property string fuente: Style.font.family
  readonly property var pestanas: [
    { icono: "\u{F0A1D}", nombre: "Tablero" },
    { icono: "\u{F0387}", nombre: "Música" },
    { icono: "\u{F04C5}", nombre: "Rendimiento" },
    { icono: "\u{F11D9}", nombre: "Escritorios" }
  ]

  // ---- Abrir / cerrar ----
  // Se abre solo con clic en uno de los iconitos de la barra. Ya abierto, pasar
  // el mouse por otro iconito o por las pestañas cambia de pestaña. Se cierra al
  // sacar el mouse de la barra y del panel.
  property bool abierto: false
  property int pestana: 0
  // Color difuminado del panel: en Música, la portada de la canción (o el
  // disco); en las demás pestañas, tu foto del tablero
  readonly property url fuenteDifuminado: pestana === 1
    ? (musica && musica.trackArtUrl ? musica.trackArtUrl : imagenes.ruta("musica-disco", Qt.resolvedUrl("tablero-musica.jpg")))
    : imagenes.ruta("avatar", Qt.resolvedUrl("tablero-avatar.jpg"))
  property bool panelHover: false
  readonly property bool cerca: bar.tableroBarHover || panelHover

  onAbiertoChanged: {
    bar.tableroAbierto = abierto
    if (abierto) datos.refrescarTodo()
  }
  onPestanaChanged: bar.tableroPestana = pestana
  onCercaChanged: {
    if (cerca) cerrar.stop()
    else if (abierto) cerrar.restart()
  }
  Connections {
    target: tablero.bar
    function onTableroPedir(p) {
      if (tablero.abierto && tablero.pestana === p) { tablero.abierto = false; return }
      tablero.pestana = p
      tablero.abierto = true
    }
    function onTableroIconoHoverChanged() {
      if (tablero.abierto && tablero.bar.tableroIconoHover >= 0) tablero.pestana = tablero.bar.tableroIconoHover
    }
    function onActivePopoutChanged() { if (tablero.bar.activePopout) tablero.abierto = false }
  }
  Timer {
    id: cerrar; interval: 450
    onTriggered: if (!tablero.cerca) tablero.abierto = false
  }

  property real s: abierto ? 1 : 0
  Behavior on s {
    NumberAnimation {
      duration: Style.duration(tablero.abierto ? 380 : 320)
      easing.type: Easing.Bezier
      easing.bezierCurve: tablero.abierto ? [0.05, 0.7, 0.1, 1.0, 1.0, 1.0] : [0.4, 0.0, 0.2, 1.0, 1.0, 1.0]
    }
  }

  // ---- Datos (solo se leen con el panel abierto) ----
  QtObject {
    id: datos
    property real cpu: 0
    property real ram: 0
    property real disco: 0
    property real temp: 0
    property string ramTexto: ""
    property string discoTexto: ""
    property string uptime: ""
    property string climaTemp: ""
    property string climaDesc: ""
    property double climaHora: 0
    property var cpuPrevio: null

    function refrescarTodo() {
      sistema.running = true
      if (Date.now() - climaHora > 30 * 60 * 1000) clima.running = true
      Hyprland.refreshWorkspaces()
      Hyprland.refreshToplevels()
    }
  }

  // Uso de CPU, memoria, disco, temperatura y tiempo encendido, en un solo paso
  Process {
    id: sistema
    command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; df -P / | tail -1; cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1; cut -d' ' -f1 /proc/uptime"]
    stdout: StdioCollector {
      onStreamFinished: {
        var l = String(text).split("\n")
        // CPU
        var c = l[0].trim().split(/\s+/).slice(1).map(Number)
        var total = c.reduce(function(a, b) { return a + b }, 0)
        var ocioso = c[3] + (c[4] || 0)
        if (datos.cpuPrevio) {
          var dt = total - datos.cpuPrevio.total, di = ocioso - datos.cpuPrevio.ocioso
          if (dt > 0) datos.cpu = Math.max(0, Math.min(1, 1 - di / dt))
        }
        datos.cpuPrevio = { total: total, ocioso: ocioso }
        // Memoria
        var mt = parseInt((l[1] || "").replace(/\D+/g, " ").trim()) || 0
        var ma = parseInt((l[2] || "").replace(/\D+/g, " ").trim()) || 0
        if (mt > 0) {
          datos.ram = (mt - ma) / mt
          datos.ramTexto = ((mt - ma) / 1048576).toFixed(1) + " / " + (mt / 1048576).toFixed(1) + " GB"
        }
        // Disco
        var d = (l[3] || "").trim().split(/\s+/)
        if (d.length >= 5) {
          datos.disco = (parseInt(d[4]) || 0) / 100
          datos.discoTexto = (parseInt(d[2]) / 1048576).toFixed(0) + " / " + (parseInt(d[1]) / 1048576).toFixed(0) + " GB"
        }
        // Temperatura
        var t = parseInt(l[4]) || 0
        datos.temp = t > 1000 ? t / 1000 : t
        // Encendido
        var seg = parseFloat(l[5]) || 0
        var h = Math.floor(seg / 3600), m = Math.floor((seg % 3600) / 60)
        datos.uptime = (h > 0 ? h + " h " : "") + m + " min"
      }
    }
  }
  Timer {
    interval: 2000; repeat: true
    running: tablero.abierto
    onTriggered: sistema.running = true
  }

  // Clima por la ubicación de la conexión (como el clima de Omarchy); cada 30 min como mucho
  Process {
    id: clima
    command: ["sh", "-c", "curl -fsS --max-time 6 \"https://wttr.in/$(\"$HOME/.local/bin/clima-lugar\")?format=%t|%C&lang=es&m\""]
    stdout: StdioCollector {
      onStreamFinished: {
        var p = String(text).trim().split("|")
        if (p.length >= 2 && p[0].length < 12 && p[1].length < 60) {
          datos.climaTemp = p[0].replace("+", "")
          datos.climaDesc = p[1]
          datos.climaHora = Date.now()
        }
      }
    }
  }

  // Reloj
  property date ahora: new Date()
  Timer { interval: 1000; repeat: true; running: tablero.abierto; triggeredOnStart: true; onTriggered: tablero.ahora = new Date() }

  // Música
  readonly property var reproductores: Mpris.players ? Mpris.players.values : []
  readonly property var musica: {
    var l = tablero.reproductores
    for (var i = 0; i < l.length; i++) if (l[i].isPlaying) return l[i]
    return l.length > 0 ? l[0] : null
  }
  Timer {
    interval: 1000; repeat: true
    running: tablero.abierto && !!tablero.musica && tablero.musica.isPlaying
    onTriggered: if (tablero.musica) tablero.musica.positionChanged()
  }
  // Nombre corto de una ventana: "org.omarchy.claude" → "claude"; apps web de Chrome → su título
  function nombreVentana(v) {
    var c = v && v.lastIpcObject && v.lastIpcObject.class ? String(v.lastIpcObject.class) : ""
    var t = v && v.title ? String(v.title) : ""
    if (c === "" || c.indexOf("chrome-") === 0) return t || c || "ventana"
    var partes = c.split(".")
    return partes[partes.length - 1]
  }
  function tiempo(seg) {
    seg = Math.max(0, Math.floor(seg || 0))
    return Math.floor(seg / 60) + ":" + ("0" + (seg % 60)).slice(-2)
  }

  // ---- Ventana ----
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData
      readonly property bool aqui: tablero.bar.tableroPantalla === "" || tablero.bar.tableroPantalla === modelData.name
      visible: aqui && tablero.bar.position === "top" && (tablero.abierto || tablero.s > 0.001)
      // Centrado en la pantalla (antes seguía a los iconitos y quedaba cargado a la derecha)
      anchors { top: true; left: true }
      margins.left: Math.round(Math.max(0, (modelData.width - implicitWidth) / 2))
      implicitWidth: tablero.anchoPanel + tablero.radio * 2
      implicitHeight: forma.yb + tablero.altoPanel + 4
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-tablero"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      // Solo el panel recibe el mouse; la franja de la barra queda para la barra
      mask: Region { item: tablero.abierto ? zonaPanel : null }

      Item {
        id: zonaPanel
        x: forma.x0; y: forma.yb
        width: tablero.anchoPanel; height: tablero.altoPanel
      }

      Item {
        id: forma
        anchors.fill: parent
        // Cuenta como "encima del panel" aunque el mouse esté sobre un botón o pestaña
        HoverHandler {
          onHoveredChanged: tablero.panelHover = hovered
        }
        readonly property real yb: tablero.bar.barSizeFor(ventana.modelData.name)
        readonly property real x0: tablero.radio
        readonly property real x1: x0 + tablero.anchoPanel
        readonly property real y1: yb + tablero.altoPanel * tablero.s
        readonly property real r: Math.min(tablero.radio, Math.max(0.01, (y1 - yb) / 2))
        readonly property real rc: Math.max(0.01, tablero.radio * tablero.s)

        Shape {
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer
          opacity: tablero.s > 0.001 ? 1 : 0
          ShapePath {
            fillColor: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, tablero.tono)
            strokeColor: "transparent"
            strokeWidth: 0
            startX: forma.x0 - forma.rc
            startY: forma.yb
            PathLine { x: forma.x1 + forma.rc; y: forma.yb }
            PathArc { x: forma.x1; y: forma.yb + forma.rc; radiusX: forma.rc; radiusY: forma.rc; direction: PathArc.Counterclockwise }
            PathLine { x: forma.x1; y: Math.max(forma.yb + forma.rc, forma.y1 - forma.r) }
            PathArc { x: forma.x1 - forma.r; y: Math.max(forma.yb + forma.rc, forma.y1); radiusX: forma.r; radiusY: forma.r }
            PathLine { x: forma.x0 + forma.r; y: Math.max(forma.yb + forma.rc, forma.y1) }
            PathArc { x: forma.x0; y: Math.max(forma.yb + forma.rc, forma.y1 - forma.r); radiusX: forma.r; radiusY: forma.r }
            PathLine { x: forma.x0; y: forma.yb + forma.rc }
            PathArc { x: forma.x0 - forma.rc; y: forma.yb; radiusX: forma.rc; radiusY: forma.rc; direction: PathArc.Counterclockwise }
          }
        }

        // Fondo teñido con el color de la imagen de la pestaña
        K.FondoDifuminado {
          x: forma.x0; y: forma.yb
          width: tablero.anchoPanel
          height: Math.max(0, forma.y1 - forma.yb)
          visible: tablero.s > 0.001
          radioAbajo: forma.r
          fuente: tablero.fuenteDifuminado
        }

        // Contenido: se recorta mientras el panel baja
        Item {
          x: forma.x0; y: forma.yb
          width: tablero.anchoPanel
          height: Math.max(0, forma.y1 - forma.yb)
          clip: true
          opacity: Math.max(0, (tablero.s - 0.55) / 0.45)

          Item {
            width: tablero.anchoPanel
            height: tablero.altoPanel

            // Pestañas
            Row {
              id: filaPestanas
              x: 16; y: 8
              width: parent.width - 32
              height: 40
              Repeater {
                model: tablero.pestanas.length
                Item {
                  id: pes
                  required property int index
                  width: filaPestanas.width / tablero.pestanas.length
                  height: filaPestanas.height
                  readonly property bool activa: tablero.pestana === index
                  Rectangle {
                    anchors.fill: parent; anchors.margins: 2
                    radius: 12
                    color: pesArea.containsMouse && !pes.activa ? K.Estilo.rellenoSuave : "transparent"
                  }
                  Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { textFormat: Text.PlainText; text: tablero.pestanas[pes.index].icono; color: pes.activa ? tablero.texto : tablero.textoTenue; font.family: tablero.fuente; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
                    Text { textFormat: Text.PlainText; text: tablero.pestanas[pes.index].nombre; color: pes.activa ? tablero.texto : tablero.textoTenue; font.family: tablero.fuente; font.pixelSize: 13; font.bold: pes.activa; anchors.verticalCenter: parent.verticalCenter }
                  }
                  MouseArea {
                    id: pesArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: tablero.pestana = pes.index
                    onClicked: tablero.pestana = pes.index
                  }
                }
              }
            }
            // Línea bajo las pestañas, con el indicador rojo que se desliza
            Rectangle { x: 16; y: 50; width: parent.width - 32; height: 1; color: K.Estilo.rellenoHover }
            Rectangle {
              y: 48; height: 3; radius: 2
              width: 46
              color: tablero.rojo
              x: 16 + (filaPestanas.width / tablero.pestanas.length) * (tablero.pestana + 0.5) - width / 2
              Behavior on x { NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
            }

            // Páginas
            Item {
              id: paginas
              x: 16; y: 62
              width: parent.width - 32
              height: parent.height - y - 14

              PaginaTablero { anchors.fill: parent; activa: tablero.pestana === 0 }
              PaginaMusica { anchors.fill: parent; activa: tablero.pestana === 1 }
              PaginaRendimiento { anchors.fill: parent; activa: tablero.pestana === 2 }
              PaginaEscritorios { anchors.fill: parent; activa: tablero.pestana === 3 }
            }
          }
        }
      }
    }
  }

  // ================= Piezas =================

  component Pagina: Item {
    property bool activa: false
    visible: opacity > 0.01
    opacity: activa ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
  }

  component Tarjeta: Rectangle {
    radius: 14
    color: tablero.tarjeta
  }

  component Texto: Text {
    textFormat: Text.PlainText
    color: tablero.texto
    font.family: tablero.fuente
    font.pixelSize: 13
    elide: Text.ElideRight
  }

  component Redonda: Item {
    id: red
    property url fuenteImagen
    property real redondeo: width / 2
    property string lugar: ""        // si tiene lugar, sale el lapicito para cambiarla
    property string nombreLugar: ""
    property bool cambiable: lugar !== ""
    HoverHandler { id: sobreRed; enabled: red.cambiable }
    property bool lista: false
    // Se crea una imagen nueva en cada cambio: si se reutiliza, el GIF nuevo se queda quieto
    Repeater {
      model: [red.fuenteImagen.toString()]
      AnimatedImage {
        // Solo se anima mientras se ve (oculto no gasta procesador)
        property bool debe: tablero.abierto
        required property string modelData
        anchors.fill: parent
        source: modelData
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        K.Reanimador { activo: parent.debe }
        opacity: status === Image.Ready ? 1 : 0
        onStatusChanged: red.lista = status === Image.Ready
        // La máscara va como efecto de la propia imagen: así el GIF sigue moviéndose
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: msk }
      }
    }
    Rectangle { id: msk; anchors.fill: parent; radius: parent.redondeo; visible: false; layer.enabled: true }
    Rectangle { anchors.fill: parent; radius: parent.redondeo; color: tablero.tarjeta; visible: !red.lista }
    Lapiz {
      visible: red.cambiable && opacity > 0.01
      x: red.redondeo >= red.width / 2 ? red.width * 0.85 - width / 2 : red.width - width - 6
      y: red.redondeo >= red.width / 2 ? red.height * 0.15 - height / 2 : 6
      mostrar: sobreRed.hovered
      onPulsado: { tablero.abierto = false; imagenes.cambiar(red.lugar, red.nombreLugar) }
    }
  }

  Imagenes { id: imagenes }

  component BotonIcono: Item {
    id: bi
    property string icono: ""
    property bool lleno: false
    property int tam: 34
    signal pulsado()
    width: tam; height: tam
    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: bi.lleno ? tablero.rojoSuave : (biArea.containsMouse ? Qt.rgba(1, 1, 1, 0.12) : "transparent")
    }
    Text { anchors.centerIn: parent; textFormat: Text.PlainText; text: bi.icono; color: tablero.texto; font.family: tablero.fuente; font.pixelSize: bi.tam * 0.5 }
    MouseArea { id: biArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bi.pulsado() }
  }

  component BarraVertical: Item {
    property real valor: 0
    property string icono: ""
    width: 22
    Rectangle {
      id: pista
      anchors { top: parent.top; bottom: etiquetaIcono.top; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
      width: 10; radius: 5
      color: K.Estilo.rellenoHover
      Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.max(parent.width, parent.height * Math.min(1, parent.parent.valor))
        radius: 5
        color: tablero.rojoSuave
        Behavior on height { NumberAnimation { duration: Style.duration(400); easing.type: K.Estilo.curva } }
      }
    }
    Text { id: etiquetaIcono; anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
      textFormat: Text.PlainText; text: parent.icono; color: tablero.textoTenue; font.family: tablero.fuente; font.pixelSize: 13 }
  }

  component Medidor: Item {
    id: med
    property real valor: 0
    property string icono: ""
    property string titulo: ""
    property string detalle: ""
    width: 150; height: 190
    Shape {
      id: arco
      width: 130; height: 130
      anchors.horizontalCenter: parent.horizontalCenter
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        fillColor: "transparent"; strokeColor: K.Estilo.rellenoHover; strokeWidth: 10; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 65; centerY: 65; radiusX: 55; radiusY: 55; startAngle: 135; sweepAngle: 270 }
      }
      ShapePath {
        fillColor: "transparent"; strokeColor: tablero.rojo; strokeWidth: 10; capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 65; centerY: 65; radiusX: 55; radiusY: 55; startAngle: 135; sweepAngle: Math.max(1, 270 * Math.min(1, med.valor)) }
      }
    }
    Column {
      anchors.centerIn: arco
      Texto { anchors.horizontalCenter: parent.horizontalCenter; text: med.icono; font.pixelSize: 20; color: tablero.textoTenue }
      Texto { anchors.horizontalCenter: parent.horizontalCenter; text: med.titulo === "Temperatura" ? Math.round(med.valor * 100) + "°" : Math.round(med.valor * 100) + "%"; font.pixelSize: 22; font.bold: true }
    }
    Column {
      anchors { top: arco.bottom; topMargin: 2; horizontalCenter: parent.horizontalCenter }
      Texto { anchors.horizontalCenter: parent.horizontalCenter; text: med.titulo; font.bold: true }
      Texto { anchors.horizontalCenter: parent.horizontalCenter; text: med.detalle; color: tablero.textoTenue; font.pixelSize: 11 }
    }
  }

  // ---------- 1. Tablero ----------
  component PaginaTablero: Pagina {
    id: pt
    readonly property real g: 10
    readonly property real alto: height
    readonly property real altoArriba: 82
    readonly property real altoAbajo: alto - altoArriba - g

    // Clima
    Tarjeta {
      id: tClima
      x: 0; y: 0; width: 180; height: pt.altoArriba
      Row {
        anchors.centerIn: parent; spacing: 12
        Texto { text: "\u{F0595}"; font.pixelSize: 38; anchors.verticalCenter: parent.verticalCenter }
        Column {
          anchors.verticalCenter: parent.verticalCenter
          Texto { text: datos.climaTemp || "—"; font.pixelSize: 22; font.bold: true }
          Texto { text: datos.climaDesc || "Sin datos"; color: tablero.textoTenue; font.pixelSize: 11; width: 90 }
        }
      }
    }
    // Usuario / sistema
    Tarjeta {
      id: tUsuario
      x: tClima.width + pt.g; y: 0; width: 290; height: pt.altoArriba
      Redonda { id: avatar; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 58; height: 58; fuenteImagen: imagenes.ruta("avatar", Qt.resolvedUrl("tablero-avatar.jpg")); lugar: "avatar"; nombreLugar: "Tu foto del tablero" }
      Column {
        anchors { left: avatar.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 3
        Texto { text: "\u{F08C7}  Arch Linux · Omarchy" }
        Texto { text: "\u{F0614}  Hyprland" }
        Texto { text: "\u{F0150}  encendida " + datos.uptime }
      }
    }
    // Reloj grande
    Tarjeta {
      id: tReloj
      x: 0; y: pt.altoArriba + pt.g; width: 90; height: pt.altoAbajo
      Column {
        anchors.centerIn: parent; spacing: 2
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(tablero.ahora, "HH"); font.pixelSize: 30; font.bold: true }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "•••"; color: tablero.rojo; font.pixelSize: 14 }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(tablero.ahora, "mm"); font.pixelSize: 30; font.bold: true }
        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: tablero.ahora.toLocaleDateString(Qt.locale("es_MX"), "ddd d"); color: tablero.textoTenue; font.pixelSize: 11 }
      }
    }
    // Calendario
    Tarjeta {
      id: tCal
      x: tReloj.width + pt.g; y: pt.altoArriba + pt.g; width: tUsuario.x + tUsuario.width - x; height: pt.altoAbajo
      readonly property var hoy: tablero.ahora
      readonly property var celdas: {
        var d = new Date(hoy.getFullYear(), hoy.getMonth(), 1)
        var inicio = (d.getDay() + 6) % 7
        var out = []
        for (var i = 0; i < 42; i++) {
          var f = new Date(hoy.getFullYear(), hoy.getMonth(), 1 - inicio + i)
          out.push({ dia: f.getDate(), mes: f.getMonth() === hoy.getMonth(), hoy: f.toDateString() === hoy.toDateString() })
        }
        return out
      }
      Texto {
        id: tituloMes
        x: 12; y: 6
        text: tablero.ahora.toLocaleDateString(Qt.locale("es_MX"), "MMMM yyyy")
        font.bold: true; font.capitalization: Font.Capitalize
      }
      Grid {
        anchors { top: tituloMes.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
        columns: 7
        columnSpacing: 0; rowSpacing: 0
        Repeater {
          model: ["L", "M", "X", "J", "V", "S", "D"]
          Texto { required property string modelData; width: (tCal.width - 20) / 7; height: 16; horizontalAlignment: Text.AlignHCenter; text: modelData; color: tablero.textoTenue; font.pixelSize: 10; font.bold: true }
        }
        Repeater {
          model: tCal.celdas
          Item {
            required property var modelData
            width: (tCal.width - 20) / 7; height: (tCal.height - tituloMes.height - 34) / 6
            Rectangle { anchors.centerIn: parent; width: 19; height: 19; radius: 9.5; color: tablero.rojo; visible: modelData.hoy }
            Texto { anchors.centerIn: parent; text: modelData.dia; font.pixelSize: 11; color: modelData.hoy ? "#111111" : (modelData.mes ? tablero.texto : Qt.rgba(1, 1, 1, 0.25)) }
          }
        }
      }
    }
    // Recursos (barras)
    Tarjeta {
      id: tRec
      x: tCal.x + tCal.width + pt.g; y: 0; width: 90; height: pt.alto
      Row {
        anchors { fill: parent; margins: 12 }
        spacing: 6
        BarraVertical { height: parent.height; valor: datos.cpu; icono: "\u{F0EE0}" }
        BarraVertical { height: parent.height; valor: datos.ram; icono: "\u{F035B}" }
        BarraVertical { height: parent.height; valor: datos.disco; icono: "\u{F02CA}" }
      }
    }
    // Música pequeña
    Tarjeta {
      x: tRec.x + tRec.width + pt.g; y: 0; width: pt.width - x; height: pt.alto
      Column {
        anchors.centerIn: parent; spacing: 6
        width: parent.width - 20
        Redonda { anchors.horizontalCenter: parent.horizontalCenter; width: 96; height: 96; fuenteImagen: tablero.musica && tablero.musica.trackArtUrl ? tablero.musica.trackArtUrl : imagenes.ruta("tablero-musica", Qt.resolvedUrl("tablero-musica.jpg")); lugar: "tablero-musica"; nombreLugar: "Música del tablero (sin canción)"; cambiable: !(tablero.musica && tablero.musica.trackArtUrl) }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: tablero.musica ? (tablero.musica.trackTitle || "Sin título") : "Nada sonando"; font.bold: true }
        Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: tablero.musica ? (tablero.musica.trackArtist || "") : ""; color: tablero.textoTenue; font.pixelSize: 11 }
        Row {
          anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
          BotonIcono { icono: "\u{F04AE}"; tam: 30; onPulsado: if (tablero.musica) tablero.musica.previous() }
          BotonIcono { icono: tablero.musica && tablero.musica.isPlaying ? "\u{F03E4}" : "\u{F040A}"; tam: 30; lleno: true; onPulsado: if (tablero.musica) tablero.musica.togglePlaying() }
          BotonIcono { icono: "\u{F04AD}"; tam: 30; onPulsado: if (tablero.musica) tablero.musica.next() }
        }
      }
    }
  }

  // ---------- 2. Música ----------
  component PaginaMusica: Pagina {
    id: pm
    readonly property var m: tablero.musica
    // Portada con anillo animado (decorativo: se mueve mientras suena)
    Item {
      id: portada
      width: 190; height: 190
      x: 40; anchors.verticalCenter: parent.verticalCenter
      property real fase: 0
      NumberAnimation on fase { from: 0; to: Math.PI * 2; duration: 2400; loops: Animation.Infinite; running: pm.activa && tablero.abierto && !!pm.m && pm.m.isPlaying }
      Repeater {
        model: 48
        Rectangle {
          required property int index
          readonly property real ang: index / 48 * Math.PI * 2
          readonly property real largo: 8 + 14 * Math.abs(Math.sin(portada.fase * 2 + index * 0.7) * Math.cos(portada.fase + index * 0.31))
          width: 4; height: largo; radius: 2
          color: tablero.rojoSuave
          x: portada.width / 2 + Math.cos(ang) * 72 - width / 2
          y: portada.height / 2 + Math.sin(ang) * 72 - height / 2
          transform: Rotation { origin.x: 2; origin.y: largo / 2; angle: ang * 180 / Math.PI + 90 }
          transformOrigin: Item.Center
        }
      }
      Redonda { anchors.centerIn: parent; width: 124; height: 124; fuenteImagen: pm.m && pm.m.trackArtUrl ? pm.m.trackArtUrl : imagenes.ruta("musica-disco", Qt.resolvedUrl("tablero-musica.jpg")); lugar: "musica-disco"; nombreLugar: "Disco de la pestaña Música (sin canción)"; cambiable: !(pm.m && pm.m.trackArtUrl) }
    }
    Column {
      id: infoMusica
      anchors { left: portada.right; leftMargin: 40; verticalCenter: parent.verticalCenter }
      width: 280
      spacing: 6
      Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: pm.m ? (pm.m.trackTitle || "Sin título") : "Nada sonando"; font.pixelSize: 16; font.bold: true }
      Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: pm.m ? (pm.m.trackArtist || "") : "Abre Spotify u otro reproductor"; color: tablero.textoTenue }
      Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: pm.m ? (pm.m.trackAlbum || "") : ""; color: tablero.textoTenue; font.pixelSize: 11 }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
        BotonIcono { icono: "\u{F04AE}"; tam: 38; onPulsado: if (pm.m) pm.m.previous() }
        BotonIcono { icono: pm.m && pm.m.isPlaying ? "\u{F03E4}" : "\u{F040A}"; tam: 46; lleno: true; onPulsado: if (pm.m) pm.m.togglePlaying() }
        BotonIcono { icono: "\u{F04AD}"; tam: 38; onPulsado: if (pm.m) pm.m.next() }
      }
      // Progreso
      Item {
        width: parent.width; height: 14
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.12) }
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          height: 4; radius: 2; color: tablero.rojo
          width: pm.m && pm.m.length > 0 ? parent.width * Math.min(1, pm.m.position / pm.m.length) : 0
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          enabled: !!pm.m && pm.m.canSeek && pm.m.length > 0
          onClicked: function(e) { pm.m.position = pm.m.length * Math.max(0, Math.min(1, e.x / width)) }
        }
      }
      Item {
        width: parent.width; height: 14
        Texto { anchors.left: parent.left; text: pm.m ? tablero.tiempo(pm.m.position) : "0:00"; color: tablero.textoTenue; font.pixelSize: 11 }
        Texto { anchors.right: parent.right; text: pm.m ? tablero.tiempo(pm.m.length) : "0:00"; color: tablero.textoTenue; font.pixelSize: 11 }
      }
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !!pm.m
        width: nombreRep.implicitWidth + 24; height: 24; radius: 12
        color: tablero.rojoSuave
        Texto { id: nombreRep; anchors.centerIn: parent; text: pm.m ? (pm.m.identity || "Reproductor") : ""; font.pixelSize: 11 }
      }
    }
    Redonda {
      anchors { left: infoMusica.right; leftMargin: 36; verticalCenter: parent.verticalCenter }
      width: 150; height: 150; redondeo: 24
      fuenteImagen: imagenes.ruta("musica-lado", Qt.resolvedUrl("tablero-musica.jpg"))
      lugar: "musica-lado"; nombreLugar: "Imagen de la pestaña Música"
    }
  }

  // ---------- 3. Rendimiento ----------
  component PaginaRendimiento: Pagina {
    Row {
      anchors.centerIn: parent
      spacing: 30
      Medidor { valor: datos.cpu; icono: "\u{F0EE0}"; titulo: "CPU"; detalle: "procesador" }
      Medidor { valor: datos.ram; icono: "\u{F035B}"; titulo: "Memoria"; detalle: datos.ramTexto }
      Medidor { valor: datos.disco; icono: "\u{F02CA}"; titulo: "Disco"; detalle: datos.discoTexto }
      Medidor { valor: datos.temp / 100; icono: "\u{F050F}"; titulo: "Temperatura"; detalle: "procesador" }
    }
  }

  // ---------- 4. Escritorios ----------
  component PaginaEscritorios: Pagina {
    id: pe
    readonly property var espacios: Hyprland.workspaces ? Hyprland.workspaces.values : []
    readonly property int enfocado: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property var numeros: {
      var maximo = 5
      for (var i = 0; i < espacios.length; i++) if (espacios[i].id > maximo && espacios[i].id < 100) maximo = espacios[i].id
      var out = []
      for (var n = 1; n <= maximo; n++) out.push(n)
      return out
    }
    function ventanasDe(n) {
      for (var i = 0; i < espacios.length; i++)
        if (espacios[i].id === n) return espacios[i].toplevels ? espacios[i].toplevels.values : []
      return []
    }
    Row {
      anchors.centerIn: parent
      spacing: 10
      Repeater {
        model: pe.numeros
        Tarjeta {
          id: ws
          required property int modelData
          readonly property bool activo: pe.enfocado === modelData
          readonly property var ventanas: pe.ventanasDe(modelData)
          width: Math.min(140, (pe.width - 10 * (pe.numeros.length - 1)) / pe.numeros.length)
          height: pe.height - 10
          color: activo ? Qt.rgba(1, 1, 1, 0.16) : (wsArea.containsMouse ? K.Estilo.rellenoHover : tablero.tarjeta)
          border.width: activo ? 1 : 0
          border.color: tablero.rojo
          Texto { x: 12; y: 8; text: ws.modelData; font.pixelSize: 22; font.bold: true }
          Texto { anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 14 }
      text: ws.ventanas.length === 0 ? "vacío" : ws.ventanas.length + (ws.ventanas.length === 1 ? " ventana" : " ventanas"); color: tablero.textoTenue; font.pixelSize: 10 }
          Column {
            x: 12; y: 44; width: parent.width - 24
            spacing: 4
            Repeater {
              model: ws.ventanas.slice(0, 6)
              Texto {
                required property var modelData
                width: parent.width
                text: "• " + tablero.nombreVentana(modelData)
                font.pixelSize: 11
              }
            }
          }
          MouseArea {
            id: wsArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Hyprland.dispatch("workspace " + ws.modelData)
          }
        }
      }
    }
  }
}
