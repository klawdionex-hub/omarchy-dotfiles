import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Datos de la bandeja de notificaciones (Estilo Kay).
// Lee el historial que ya guarda el motor de Omarchy (no es un segundo sistema
// de notificaciones) y lleva aparte, en su propio archivo, qué ya viste y qué
// quitaste de la bandeja. Nunca escribe en los archivos de Omarchy.
Item {
  id: avisos
  visible: false

  // Proxy del servicio de Omarchy (solo no molestar); lo pasa la barra.
  property var servicio: null
  readonly property bool silencio: !!(servicio && servicio.doNotDisturb)
  function alternarSilencio() { if (servicio) servicio.setDoNotDisturb(!silencio) }

  readonly property string dirOmarchy: Quickshell.env("HOME") + "/.local/state/omarchy/notifications"
  readonly property string dirPropio: Quickshell.env("HOME") + "/.local/state/kaycabel-avisos"

  property var historial: []
  property var enPantalla: []
  // Estado propio: hasta cuándo ya viste, desde cuándo limpiaste, y las quitadas una a una
  property real vistoHasta: 0
  property real limpiadoHasta: 0
  property var quitadas: []
  property bool estadoCargado: false

  FileView {
    path: avisos.dirOmarchy + "/history.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: avisos.historial = avisos.leer(text())
  }
  FileView {
    path: avisos.dirOmarchy + "/live.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: avisos.enPantalla = avisos.leer(text())
  }
  FileView {
    id: archivoEstado
    path: avisos.dirPropio + "/estado.json"
    printErrors: false
    onLoaded: {
      try {
        var d = JSON.parse(text())
        avisos.vistoHasta = Number(d.vistoHasta) || 0
        avisos.limpiadoHasta = Number(d.limpiadoHasta) || 0
        avisos.quitadas = Array.isArray(d.quitadas) ? d.quitadas : []
      } catch (e) {}
      avisos.estadoCargado = true
    }
    onLoadFailed: avisos.estadoCargado = true
  }
  Process { id: crearDir; command: ["mkdir", "-p", avisos.dirPropio] }
  Component.onCompleted: crearDir.running = true

  function guardar() {
    // Las quitadas solo importan mientras siguen en el historial
    var vivas = {}
    for (var i = 0; i < todas.length; i++) vivas[todas[i].key] = true
    var q = quitadas.filter(function(k) { return vivas[k] })
    archivoEstado.setText(JSON.stringify({ vistoHasta: vistoHasta, limpiadoHasta: limpiadoHasta, quitadas: q }) + "\n")
  }

  function leer(t) {
    try {
      var d = JSON.parse(t)
      var l = Array.isArray(d) ? d : (d && Array.isArray(d.entries) ? d.entries : [])
      return l.filter(function(e) { return e && e.key && String(e.app || "") !== "omarchy-action" })
    } catch (e) { return [] }
  }

  // Todas las de la bandeja, la más nueva primero (en pantalla + historial)
  readonly property var todas: {
    var visto = {}, out = []
    var junta = enPantalla.concat(historial)
    for (var i = 0; i < junta.length; i++) {
      var e = junta[i]
      if (visto[e.key]) continue
      visto[e.key] = true
      if ((Number(e.ts) || 0) <= limpiadoHasta) continue
      if (quitadas.indexOf(e.key) >= 0) continue
      out.push(e)
    }
    out.sort(function(a, b) { return (Number(b.ts) || 0) - (Number(a.ts) || 0) })
    return out
  }

  // Agrupadas por app, el grupo con la más reciente primero
  readonly property var grupos: {
    var orden = [], mapa = {}
    for (var i = 0; i < todas.length; i++) {
      var e = todas[i]
      var g = String(e.groupKey || ("app:" + String(e.app || "otra").toLowerCase()))
      if (!mapa[g]) { mapa[g] = { clave: g, app: avisos.nombreDe(e), icono: String(e.appIcon || ""), lista: [] }; orden.push(mapa[g]) }
      mapa[g].lista.push(e)
    }
    return orden
  }

  // Las de páginas web llegan como "Google Chrome"; el sitio viene en groupKey ("web:web.whatsapp.com")
  function nombreDe(e) {
    var g = String(e.groupKey || "")
    if (g.indexOf("web:") === 0) {
      var h = g.slice(4).replace(/^www\./, "")
      if (h.indexOf("whatsapp") >= 0) return "WhatsApp"
      if (h.indexOf("discord") >= 0) return "Discord"
      if (h.indexOf("spotify") >= 0) return "Spotify"
      if (h.indexOf("youtube") >= 0) return "YouTube"
      return h
    }
    return String(e.app || "Notificación")
  }

  readonly property int sinLeer: {
    if (!estadoCargado) return 0
    var n = 0
    for (var i = 0; i < todas.length; i++) if ((Number(todas[i].ts) || 0) > vistoHasta) n++
    return n
  }

  function marcarVistas() {
    var m = vistoHasta
    for (var i = 0; i < todas.length; i++) m = Math.max(m, Number(todas[i].ts) || 0)
    if (m === vistoHasta) return
    vistoHasta = m
    guardar()
  }
  function quitar(clave) {
    if (quitadas.indexOf(clave) >= 0) return
    quitadas = quitadas.concat([clave])
    guardar()
  }
  function quitarGrupo(g) {
    var q = quitadas.slice()
    for (var i = 0; i < g.lista.length; i++) if (q.indexOf(g.lista[i].key) < 0) q.push(g.lista[i].key)
    quitadas = q
    guardar()
  }
  function limpiarTodo() {
    limpiadoHasta = Date.now() / 1000
    quitadas = []
    marcarVistas()
    guardar()
  }

  // Abrir: la acción que dejó la app (si la hay); si no, enfocar su ventana
  function abrir(e) {
    try {
      var argv = e.execArgv ? JSON.parse(e.execArgv) : null
      if (Array.isArray(argv) && argv.length > 0 && argv.every(function(a) { return typeof a === "string" })) {
        Quickshell.execDetached(argv)
        return true
      }
    } catch (x) {}
    var app = String(e.app || "").toLowerCase()
    if (!app) return false
    var vs = Hyprland.toplevels ? Hyprland.toplevels.values : []
    for (var i = 0; i < vs.length; i++) {
      var o = vs[i].lastIpcObject || {}
      var c = String(o["class"] || "").toLowerCase()
      if (c && (c.indexOf(app) >= 0 || app.indexOf(c) >= 0) && o.address) {
        Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + o.address + "\" })")
        return true
      }
    }
    return false
  }

  // "hace 5 min"
  property date ahora: new Date()
  Timer { interval: 60000; running: true; repeat: true; onTriggered: avisos.ahora = new Date() }
  function hace(ts) {
    var s = Math.max(0, ahora.getTime() / 1000 - (Number(ts) || 0))
    if (s < 60) return "ahora"
    if (s < 3600) return "hace " + Math.floor(s / 60) + " min"
    if (s < 86400) return "hace " + Math.floor(s / 3600) + " h"
    if (s < 172800) return "ayer"
    return "hace " + Math.floor(s / 86400) + " días"
  }
}
