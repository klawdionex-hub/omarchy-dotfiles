import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Widgets sobre el fondo de pantalla.
// Fase 1: reloj y calendario. Fase 2: clima, música, recursos, notas y pendientes.
//
// Viven en la capa "bottom": encima del fondo y debajo de las ventanas. Se
// arrastran con el mouse y su posición se guarda en
// ~/.local/state/kaycabel-widgets/posiciones.json.
//
// Ahorro de energía:
// - nada se anima en bucle; el reloj se redibuja una vez por minuto;
// - cada widget sabe si una ventana lo tapa entero (seVe) y entonces deja de
//   actualizarse (recursos no lee el sistema, el clima no pide datos, la
//   barrita de la música no avanza);
// - saber qué tapa qué no cuesta nada: se recalcula solo cuando Hyprland avisa
//   que se abrió, cerró o movió una ventana o se cambió de escritorio.
//
// Ideas tomadas de end4-pC (pctrade, GPL-3.0), basado en illogical-impulse (end-4).
Item {
  id: root

  property var shell: null

  // ---- Estilo (igual que el tablero) ----
  readonly property color textoTenue: Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.6)
  readonly property color acento: Qt.rgba(0.88, 0.88, 0.88, 1)
  readonly property var idioma: Qt.locale(Commons.I18n.formatLocale)
  function mayuscula(t) { return t.length ? t.charAt(0).toUpperCase() + t.slice(1) : t }

  readonly property string carpeta: Quickshell.env("HOME") + "/.local/state/kaycabel-widgets"

  // ---- Hora: un solo temporizador que despierta al cambiar el minuto ----
  property date ahora: new Date()
  function msHastaSiguienteMinuto() { return 60000 - (Date.now() % 60000) + 40 }
  Timer {
    interval: root.msHastaSiguienteMinuto()
    running: true
    onTriggered: {
      root.ahora = new Date()
      interval = root.msHastaSiguienteMinuto()
      restart()
    }
  }

  // ---- ¿Qué ventanas hay en el escritorio que se ve? ----
  // Lista de rectángulos {x,y,w,h}; los widgets la usan para saber si están tapados.
  property var ventanas: []
  function calcularVentanas() {
    var mon = Hyprland.focusedMonitor
    var ws = mon && mon.activeWorkspace ? mon.activeWorkspace.id : -99999
    var mx = mon ? mon.x : 0, my = mon ? mon.y : 0
    var res = []
    var l = Hyprland.toplevels.values
    for (var i = 0; i < l.length; i++) {
      var o = l[i].lastIpcObject
      if (!o || !o.at || !o.size || !o.workspace) continue
      if (o.workspace.id !== ws || o.hidden) continue
      res.push({ x: o.at[0] - mx, y: o.at[1] - my, w: o.size[0], h: o.size[1] })
    }
    root.ventanas = res
  }
  // true si alguna ventana cubre por completo el rectángulo
  function tapado(x, y, w, h, lista) {
    for (var i = 0; i < lista.length; i++) {
      var v = lista[i]
      if (v.x <= x && v.y <= y && v.x + v.w >= x + w && v.y + v.h >= y + h) return true
    }
    return false
  }
  Timer {
    id: refrescarVentanas
    interval: 250
    onTriggered: Hyprland.refreshToplevels()
  }
  Timer { id: recalcular; interval: 120; onTriggered: root.calcularVentanas() }
  Connections {
    target: Hyprland
    function onRawEvent(ev) {
      switch (ev.name) {
        case "openwindow": case "closewindow": case "movewindowv2": case "changefloatingmode":
        case "fullscreen": case "workspacev2": case "focusedmonv2":
        case "minimized": case "togglegroup":
          refrescarVentanas.restart()
          recalcular.interval = 450
          recalcular.restart()
      }
    }
  }
  Component.onCompleted: { Hyprland.refreshToplevels(); recalcular.interval = 600; recalcular.restart() }

  // ---- Posiciones guardadas ----
  readonly property var porDefecto: ({
    reloj: { x: 60, y: 50 },
    calendario: { x: 60, y: 210 },
    clima: { x: 60, y: 500 },
    visualizador: { x: 533, y: 50 },
    pendientes: { x: 533, y: 166 },
    musica: { x: 986, y: 50 },
    recursos: { x: 986, y: 182 },
    notas: { x: 986, y: 298 }
  })
  property var posiciones: porDefecto
  property bool cargado: false

  FileView {
    id: archivoPos
    path: root.carpeta + "/posiciones.json"
    printErrors: false
    onLoaded: {
      try {
        var datos = JSON.parse(archivoPos.text())
        var res = {}
        for (var k in root.porDefecto) {
          var p = datos[k]
          res[k] = (p && isFinite(p.x) && isFinite(p.y)) ? { x: Number(p.x), y: Number(p.y) } : root.porDefecto[k]
        }
        root.posiciones = res
      } catch (e) {
        console.log("[kaycabel.widgets] posiciones ilegibles, uso las de fábrica")
      }
      root.cargado = true
    }
    onLoadFailed: root.cargado = true
  }
  function guardarPosicion(nombre, x, y) {
    var res = {}
    for (var k in root.posiciones) res[k] = root.posiciones[k]
    res[nombre] = { x: Math.round(x), y: Math.round(y) }
    root.posiciones = res
    archivoPos.setText(JSON.stringify(res, null, 2) + "\n")
  }

  // ---- Clima (wttr.in, a lo más cada 30 min y solo si alguien lo mira) ----
  property var clima: ({ ok: false, temp: "", desc: "", sensacion: "", humedad: "", viento: "", simbolo: "" })
  property double climaHora: 0
  property double climaIntento: 0
  function pedirClima() {
    var ahoraMs = Date.now()
    if (ahoraMs - climaHora < 30 * 60 * 1000) return
    if (ahoraMs - climaIntento < 5 * 60 * 1000) return   // si falló, reintenta en 5 min
    if (procClima.running) return
    climaIntento = ahoraMs
    procClima.running = true
  }
  Process {
    id: procClima
    command: ["sh", "-c", "curl -fsS --max-time 8 --max-filesize 4096 \"https://wttr.in/$(\"$HOME/.local/bin/clima-lugar\")?format=%t|%C|%f|%h|%w|%x&lang=es&m\""]
    stdout: StdioCollector {
      onStreamFinished: {
        var p = String(text).trim().split("|")
        if (p.length < 6 || p[0].length > 12 || p[1].length > 60) return
        for (var i = 2; i < 6; i++) if (p[i].length > 20) return
        root.clima = {
          ok: true,
          temp: p[0].replace("+", ""),
          desc: p[1],
          sensacion: p[2].replace("+", ""),
          humedad: p[3],
          viento: p[4].replace(/[^\d\s\w\/.,]/g, "").trim(),
          simbolo: p[5].trim()
        }
        root.climaHora = Date.now()
      }
    }
  }

  // ---- Sistema (para el widget de recursos; solo cuando lo pide) ----
  property var sistema: ({ cpu: 0, ram: 0, disco: 0, temp: 0, bateria: 0, cargando: false })
  property var cpuPrevio: null
  function leerSistema() { if (!procSistema.running) procSistema.running = true }
  Process {
    id: procSistema
    command: ["sh", "-c", "head -1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; df -P / | tail -1; cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1; cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo 0; cat /sys/class/power_supply/BAT0/status 2>/dev/null || echo ?"]
    stdout: StdioCollector {
      onStreamFinished: {
        var l = String(text).split("\n")
        var r = { cpu: root.sistema.cpu, ram: 0, disco: 0, temp: 0, bateria: 0, cargando: false }
        var c = (l[0] || "").trim().split(/\s+/).slice(1).map(Number)
        var total = c.reduce(function(a, b) { return a + b }, 0)
        var ocioso = (c[3] || 0) + (c[4] || 0)
        if (root.cpuPrevio) {
          var dt = total - root.cpuPrevio.total, di = ocioso - root.cpuPrevio.ocioso
          if (dt > 0) r.cpu = Math.max(0, Math.min(1, 1 - di / dt))
        }
        root.cpuPrevio = { total: total, ocioso: ocioso }
        var mt = parseInt((l[1] || "").replace(/\D+/g, " ").trim()) || 0
        var ma = parseInt((l[2] || "").replace(/\D+/g, " ").trim()) || 0
        if (mt > 0) r.ram = (mt - ma) / mt
        var d = (l[3] || "").trim().split(/\s+/)
        if (d.length >= 5) r.disco = (parseInt(d[4]) || 0) / 100
        var t = parseInt(l[4]) || 0
        r.temp = t > 1000 ? t / 1000 : t
        r.bateria = Math.max(0, Math.min(100, parseInt(l[5]) || 0))
        r.cargando = /^(Charging|Full)/.test(l[6] || "")
        root.sistema = r
      }
    }
  }

  // ---- ¿Está instalado cava? (para el visualizador) ----
  property bool hayCava: false
  Process {
    running: true
    command: ["sh", "-c", "command -v cava >/dev/null && echo si"]
    stdout: StdioCollector { onStreamFinished: root.hayCava = String(text).indexOf("si") === 0 }
  }

  // ---- Notas ----
  property string textoNotas: ""
  FileView {
    id: archivoNotas
    path: root.carpeta + "/notas.txt"
    printErrors: false
    onLoaded: root.textoNotas = archivoNotas.text()
  }
  function guardarNotas(t) {
    root.textoNotas = t
    archivoNotas.setText(t)
  }

  // ---- Pendientes ----
  property var pendientes: []
  FileView {
    id: archivoPend
    path: root.carpeta + "/pendientes.json"
    printErrors: false
    onLoaded: {
      try {
        var d = JSON.parse(archivoPend.text())
        var res = []
        for (var i = 0; i < d.length && i < 100; i++)
          if (d[i] && typeof d[i].texto === "string") res.push({ texto: d[i].texto.slice(0, 200), hecho: !!d[i].hecho })
        root.pendientes = res
      } catch (e) {
        console.log("[kaycabel.widgets] pendientes ilegibles")
      }
    }
  }
  function guardarPendientes(lista) {
    root.pendientes = lista
    archivoPend.setText(JSON.stringify(lista, null, 2) + "\n")
  }
  function agregarPendiente(t) { guardarPendientes(root.pendientes.concat([{ texto: t, hecho: false }])) }
  function marcarPendiente(i) {
    var l = root.pendientes.slice()
    if (!l[i]) return
    l[i] = { texto: l[i].texto, hecho: !l[i].hecho }
    guardarPendientes(l)
  }
  function borrarPendiente(i) {
    var l = root.pendientes.slice()
    l.splice(i, 1)
    guardarPendientes(l)
  }

  // ---- Ajustes de los widgets: cuáles se ocultan y si están fijos ----
  property var ocultos: ({})
  property bool bloqueados: false
  FileView {
    id: archivoAjustes
    path: root.carpeta + "/ajustes.json"
    printErrors: false
    onLoaded: {
      try {
        var d = JSON.parse(archivoAjustes.text())
        var o = {}
        if (d.ocultos) for (var k in root.porDefecto) if (d.ocultos[k] === true) o[k] = true
        root.ocultos = o
        root.bloqueados = d.bloqueados === true
      } catch (e) {
        console.log("[kaycabel.widgets] ajustes ilegibles")
      }
    }
  }
  function guardarAjustes() {
    archivoAjustes.setText(JSON.stringify({ ocultos: root.ocultos, bloqueados: root.bloqueados }, null, 2) + "\n")
  }
  function ponerOculto(nombre, oculto) {
    var o = {}
    for (var k in root.ocultos) if (root.ocultos[k]) o[k] = true
    if (oculto) o[nombre] = true
    else delete o[nombre]
    root.ocultos = o
    guardarAjustes()
  }
  function ponerBloqueo(b) { root.bloqueados = b; guardarAjustes() }

  // ---- Menú de personalización (lo abre el botón de la barra lateral) ----
  property bool menuAbierto: false
  Menu { w: root }

  // ---- DropShelf (se abre desde el menú) ----
  property bool estanteAbierto: false
  DropShelf { w: root }
  ShellIpc {
    target: "kaycabel.widgets"
    function toggle() { root.menuAbierto = !root.menuAbierto }
    function open() { root.menuAbierto = true }
    function close() { root.menuAbierto = false }
    function dropshelf() { root.estanteAbierto = !root.estanteAbierto }
    function muestrario() { root.muestrarioAbierto = !root.muestrarioAbierto }
  }

  // ---- Muestrario del Estilo Kay (no existe mientras está cerrado) ----
  property bool muestrarioAbierto: false
  Loader {
    id: cargaMuestrario
    active: root.muestrarioAbierto
    source: Qt.resolvedUrl("../kaycabel.estilo/Muestrario.qml")
    Connections {
      target: cargaMuestrario.item
      ignoreUnknownSignals: true
      function onCerrar() { root.muestrarioAbierto = false }
    }
  }

  // ---- Ventana con los widgets ----
  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData
      visible: root.cargado
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-widgets"
      WlrLayershell.layer: WlrLayer.Bottom
      // OnDemand: el teclado llega solo al hacer clic en notas o pendientes
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
      // Solo los widgets reciben el mouse; el resto del escritorio queda libre
      mask: Region {
        regions: [
          Region { item: wReloj.visible ? wReloj : null },
          Region { item: wCalendario.visible ? wCalendario : null },
          Region { item: wClima.visible ? wClima : null },
          Region { item: wMusica.visible ? wMusica : null },
          Region { item: wRecursos.visible ? wRecursos : null },
          Region { item: wNotas.visible ? wNotas : null },
          Region { item: wPendientes.visible ? wPendientes : null },
          Region { item: wVisualizador.visible ? wVisualizador : null }
        ]
      }

      Item {
        anchors.fill: parent
        Reloj { id: wReloj; w: root }
        Calendario { id: wCalendario; w: root }
        Clima { id: wClima; w: root }
        Musica { id: wMusica; w: root }
        Recursos { id: wRecursos; w: root }
        Notas { id: wNotas; w: root }
        Pendientes { id: wPendientes; w: root }
        Visualizador { id: wVisualizador; w: root }
      }
    }
  }
}
