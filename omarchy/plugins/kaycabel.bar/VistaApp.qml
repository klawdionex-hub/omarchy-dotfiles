import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Vista previa de apps (2026-12-25), estilo mini perfil de Discord/Steam: al
// dejar el cursor 1.5 s sobre una app de la barra lateral se infla una burbuja
// a su derecha con un fondo de perfil y tu foto (los dos cambiables con el
// lapicito) e información en vivo de la app. No existe mientras está cerrada y
// no consulta nada por su cuenta: usa ventanas, música y la bandeja que el
// escritorio ya tiene. Se apaga en Personalización → Barra lateral.
Item {
  id: vista
  required property var lateral
  required property var bar

  readonly property var app: lateral.vistaDatos          // { id, nombre, icono, ventanas, direcciones, escritorios }
  readonly property bool activa: !!app
  readonly property int ancho: 340

  // Qué app es, para saber qué mostrar
  // Mientras se recoge, sigue mostrando la última app (no cambia el texto a medio cerrar)
  readonly property var appVista: app || ultima
  readonly property string tipo: {
    if (!appVista) return ""
    var i = String(appVista.id).toLowerCase()
    if (i.indexOf("spotify") >= 0) return "spotify"
    if (i.indexOf("discord") >= 0) return "discord"
    if (i.indexOf("whatsapp") >= 0) return "whatsapp"
    if (i.indexOf("claude") >= 0) return "claude"
    return "otra"
  }
  readonly property string nombreApp: ({ spotify: "Spotify", discord: "Discord", whatsapp: "WhatsApp", claude: "Claude" })[tipo]
                                       || (appVista ? appVista.nombre : "")
  readonly property string tituloVentana: appVista && appVista.ventanas.length > 0 ? String(appVista.ventanas[0].title || "") : ""
  // "(191) Discord | Amigos" → 191
  readonly property int sinLeer: {
    var m = tituloVentana.match(/^\((\d+)\)/)
    return m ? Number(m[1]) : 0
  }

  // Notificaciones de esta app que hay en la bandeja (las 2 más nuevas)
  readonly property var avisosApp: {
    if (!app || !bar.avisos) return []
    var clave = tipo !== "otra" ? tipo : String(app.nombre).toLowerCase()
    var out = []
    var t = bar.avisos.todas
    for (var i = 0; i < t.length && out.length < 2; i++) {
      var e = t[i]
      var texto = (String(e.app) + " " + String(e.source) + " " + String(e.groupKey) + " " + String(e.body) + " " + String(e.summary)).toLowerCase()
      if (texto.indexOf(clave) >= 0) out.push(e)
    }
    return out
  }

  // Música: el reproductor de Spotify (la app web sale como Chrome en MPRIS)
  readonly property var reproductor: {
    var ps = Mpris.players ? Mpris.players.values : []
    var mejor = null
    for (var i = 0; i < ps.length; i++) {
      var p = ps[i]
      var pista = (String(p.identity) + " " + String(p.desktopEntry) + " " + String(p.trackArtUrl)).toLowerCase()
      if (pista.indexOf("spotify") >= 0 || pista.indexOf("scdn") >= 0) return p
      if (!mejor && p.trackTitle) mejor = p
    }
    return mejor
  }
  readonly property bool hayMusica: tipo === "spotify" && !!reproductor && !!reproductor.trackTitle

  // Cada app tiene su propio fondo y foto: «chrome-www.reddit.com__-Default» → «reddit-com»
  readonly property string claveApp: {
    if (!appVista) return "otra"
    var k = String(appVista.id).toLowerCase()
      .replace(/^chrome-/, "").replace(/__.*$/, "").replace(/^www\./, "")
      .replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 40)
    return k || "otra"
  }
  readonly property string lugarPerfil: "perfil-" + (tipo && tipo !== "otra" ? tipo : claveApp)

  // ---------- Funciones prácticas (2026-12-30) ----------
  // App web de Chrome: «chrome-open.spotify.com__-Default» → «open.spotify.com»
  readonly property bool esWeb: !!appVista && String(appVista.id).indexOf("chrome-") === 0
  readonly property string hostWeb: esWeb ? String(appVista.id).replace(/^chrome-/, "").replace(/__.*$/, "") : ""
  // Accesos rápidos: direcciones de la propia app (abren en una ventana nueva de la app)
  readonly property var accesos: {
    var h = hostWeb.replace(/^www\./, "")
    var m = {
      "open.spotify.com": [["\u{F0349}", "Buscar", "/search"], ["\u{F0CB8}", "Biblioteca", "/collection"], ["\u{F02D1}", "Me gusta", "/collection/tracks"]],
      "discord.com": [["\u{F0369}", "Mensajes", "/channels/@me"], ["\u{F0349}", "Explorar", "/discovery"]],
      "reddit.com": [["\u{F02DC}", "Inicio", "/"], ["\u{F0238}", "Populares", "/r/popular"], ["\u{F00C0}", "Guardados", "/user/me/saved"]],
      "pinterest.com": [["\u{F0415}", "Crear pin", "/pin-creation-tool/"], ["\u{F0349}", "Explorar", "/ideas/"]],
      "youtube.com": [["\u{F05C3}", "Suscripciones", "/feed/subscriptions"], ["\u{F0954}", "Ver luego", "/playlist?list=WL"], ["\u{F02DA}", "Historial", "/feed/history"]],
      "netflix.com": [["\u{F0412}", "Mi lista", "/browse/my-list"], ["\u{F0E2A}", "Novedades", "/latest"]],
      "claude.ai": [["\u{F0415}", "Nueva conversación", "/new"], ["\u{F024B}", "Proyectos", "/projects"]]
    }
    return m[h] || []
  }
  function abrirWeb(ruta) { Quickshell.execDetached(["omarchy-launch-webapp", "https://" + hostWeb + ruta]) }
  function nuevaVentana() {
    if (!appVista) return
    if (esWeb) { abrirWeb("/"); return }
    var e = DesktopEntries.heuristicLookup(appVista.id)
    if (e) e.execute()
  }
  function cerrarTodas() {
    if (!appVista) return
    var v = appVista.ventanas.slice()
    lateral.cerrarVista()
    for (var i = 0; i < v.length; i++) v[i].close()
  }
  property var appReinicio: null
  function reiniciar() {
    appReinicio = { id: appVista.id, web: esWeb, host: hostWeb }
    cerrarTodas()
    relanzar.restart()
  }
  Timer {
    id: relanzar; interval: 1500
    onTriggered: {
      var r = vista.appReinicio
      if (!r) return
      if (r.web) Quickshell.execDetached(["omarchy-launch-webapp", "https://" + r.host + "/"])
      else { var e = DesktopEntries.heuristicLookup(r.id); if (e) e.execute() }
      vista.appReinicio = null
    }
  }
  // Ventana elegida (la última miniatura señalada) para «Mover a»
  property int elegida: 0
  function moverA(n) {
    if (!appVista) return
    var dir = appVista.direcciones[Math.min(elegida, appVista.direcciones.length - 1)]
    Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.window.move({ workspace = '" + n + "', follow = false, window = 'address:" + dir + "' }))"])
  }

  // Consumo: memoria y procesador (solo se mide con la vista abierta, cada 3 s)
  property int memoria: 0
  property int procesador: 0
  property var pids: []
  Process {
    id: medir
    stdout: StdioCollector {
      onStreamFinished: {
        var c = String(text).trim().split(/\s+/)
        vista.memoria = Number(c[0]) || 0
        vista.procesador = Number(c[1]) || 0
        vista.pids = c.slice(2)
      }
    }
  }
  Timer {
    running: vista.activa
    interval: 3000; repeat: true; triggeredOnStart: true
    onTriggered: {
      if (medir.running || !vista.app) return
      medir.command = [Quickshell.env("HOME") + "/.config/omarchy/plugins/kaycabel.bar/consumo.sh"].concat(vista.app.direcciones)
      medir.running = true
    }
  }
  function textoMemoria(mb) { return mb >= 1024 ? (mb / 1024).toFixed(1) + " GB" : mb + " MB" }

  // Sonido de la app: sus flujos de audio en PipeWire (las apps web comparten
  // el de Chrome, así que ahí se controla todo Chrome)
  readonly property var flujos: {
    if (!activa || !appVista) return []
    var ns = Pipewire.nodes ? Pipewire.nodes.values : []
    var clave = String(appVista.nombre || "").toLowerCase().split(" ")[0]
    var out = []
    for (var i = 0; i < ns.length; i++) {
      var n = ns[i]
      if (!n || !n.isStream || n.isSink || !n.audio) continue
      var pr = n.properties || {}
      var bin = String(pr["application.process.binary"] || "").toLowerCase()
      var nom = String(pr["application.name"] || "").toLowerCase()
      var pid = String(pr["application.process.id"] || "")
      var es = esWeb ? (bin.indexOf("chrome") >= 0 || nom.indexOf("chrome") >= 0)
                     : (pids.indexOf(pid) >= 0 || (clave.length > 2 && (bin.indexOf(clave) >= 0 || nom.indexOf(clave) >= 0)))
      if (es) out.push(n)
    }
    return out
  }
  PwObjectTracker { objects: vista.flujos }
  readonly property bool haySonido: flujos.length > 0 && !!flujos[0].audio
  readonly property real volumen: haySonido ? flujos[0].audio.volume : 0
  readonly property bool mudo: haySonido && flujos[0].audio.muted
  function ponerVolumen(v) { for (var i = 0; i < flujos.length; i++) if (flujos[i].audio) flujos[i].audio.volume = Math.max(0, Math.min(1, v)) }
  function alternarMudo() { var m = !mudo; for (var i = 0; i < flujos.length; i++) if (flujos[i].audio) flujos[i].audio.muted = m }

  Imagenes { id: imagenes }
  // Si la app aún no tiene imagen propia, usa la general de antes («perfil-otra»)
  readonly property string lugarFondo: lugarPerfil
  readonly property string fuenteFondo: hayMusica && reproductor.trackArtUrl && !imagenes.mapa[lugarFondo]
                                        ? reproductor.trackArtUrl : imagenes.ruta(lugarFondo, tipo === "otra" ? imagenes.ruta("perfil-otra", "") : "")
  readonly property string fuenteAvatar: imagenes.ruta(lugarPerfil + "-avatar", imagenes.ruta(tipo === "otra" ? "perfil-otra-avatar" : "avatar", imagenes.ruta("avatar", "")))

  // Abrir / cerrar: se infla con rebote y se desinfla al irse
  property real inflado: 0
  property real visibilidad: 0
  property var ultima: null            // lo último mostrado, para dibujar mientras se desinfla
  onAppChanged: { if (app) ultima = app; elegida = 0 }
  // Estilo Caelestia: al abrir, el vidrio se extiende desde la barra y el contenido
  // aparece mientras se estira; al cerrar, el contenido se apaga primero y el vidrio
  // se recoge de regreso dentro de la barra (sin desvanecerse de golpe).
  onActivaChanged: {
    if (!activa) { memoria = 0; procesador = 0 }
    if (activa) { recoger.stop(); apagar.stop(); extender.restart(); encender.restart() }
    else { extender.stop(); encender.stop(); apagar.restart(); recoger.restart() }
  }
  NumberAnimation { id: extender; target: vista; property: "inflado"; to: 1; duration: Style.duration(480); easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0] }
  SequentialAnimation {
    id: encender
    PauseAnimation { duration: Style.duration(170) }
    NumberAnimation { target: vista; property: "visibilidad"; to: 1; duration: Style.duration(280); easing.type: Easing.OutCubic }
  }
  NumberAnimation { id: apagar; target: vista; property: "visibilidad"; to: 0; duration: Style.duration(160); easing.type: Easing.OutQuad }
  SequentialAnimation {
    id: recoger
    PauseAnimation { duration: Style.duration(80) }
    NumberAnimation { target: vista; property: "inflado"; to: 0; duration: Style.duration(400); easing.type: Easing.Bezier; easing.bezierCurve: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0] }
  }

  function tiempo(s) {
    s = Math.max(0, Math.floor(Number(s) || 0))
    var m = Math.floor(s / 60), r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

  component Texto: Text {
    textFormat: Text.PlainText
    color: K.Estilo.texto
    font.family: Style.font.family
    font.pixelSize: 13
    elide: Text.ElideRight
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData
      readonly property bool aqui: vista.lateral.vistaPantalla === "" || vista.lateral.vistaPantalla === modelData.name
      visible: aqui && (vista.activa || vista.inflado > 0.001)
      // Igual que la barra lateral: empieza debajo de la barra de arriba
      anchors { top: true; bottom: true; left: true }
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 0
      implicitWidth: vista.lateral.grosor + vista.ancho + 16
      color: "transparent"
      WlrLayershell.namespace: "kaycabel-vista"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region { item: vista.activa ? burbuja : null }

      // Forma revelada (estilo Caelestia): sale como pancita a la altura del icono
      // y crece a lo ancho y a lo alto; al cerrar se encoge y se mete en la barra.
      readonly property real oy: Math.min(burbuja.height, Math.max(0, vista.lateral.vistaY - burbuja.y))
      readonly property real altoMin: Math.min(34, burbuja.height)
      readonly property real altoV: altoMin + (burbuja.height - altoMin) * vista.inflado
      readonly property real arribaV: burbuja.y + oy * (1 - altoV / Math.max(1, burbuja.height))
      readonly property real anchoV: vista.ancho * vista.inflado
      Extension {
        orilla: vista.lateral.grosor
        arriba: ventana.arribaV
        ancho: ventana.anchoV
        alto: ventana.altoV
        curva: 20 * Math.min(1, vista.inflado * 2.5)
        color: vista.lateral.colorVidrio
      }

      Item {
        id: burbuja
        x: vista.lateral.grosor
        // A la altura de la app, sin salirse de la pantalla
        y: Math.round(Math.max(10, Math.min(ventana.height - height - 10, vista.lateral.vistaY - 40)))
        width: vista.ancho
        height: contenidoVista.implicitHeight
        Behavior on y { enabled: vista.inflado > 0.9; NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: K.Estilo.curva } }
        HoverHandler { onHoveredChanged: vista.lateral.encimaVista = hovered }

        // Todo recortado a la forma de burbuja
        // Forma: esquinas redondas solo del lado derecho (el izquierdo se pega a la barra)
        Item {
          id: mascara; anchors.fill: parent; visible: false; layer.enabled: true; clip: true
          Rectangle {
            x: -22
            y: ventana.arribaV - burbuja.y
            width: ventana.anchoV + 22
            height: ventana.altoV
            radius: Math.min(22, ventana.anchoV / 2, ventana.altoV / 2)
          }
        }
        Item {
          id: contenidoVista
          width: parent.width
          implicitHeight: columna.y + columna.implicitHeight + 16
          height: implicitHeight
          layer.enabled: true
          layer.effect: MultiEffect { maskEnabled: true; maskSource: mascara }


          // Toda la tarjeta teñida con el color difuminado del banner
          Item {
            anchors.fill: parent
            opacity: vista.visibilidad
            K.FondoDifuminado { anchors.fill: parent; fuente: vista.fuenteFondo }
          }

          // ---- Fondo de perfil ----
          Item {
            id: fondo
            width: parent.width; height: 120
            opacity: vista.visibilidad
            Rectangle { anchors.fill: parent; color: K.Estilo.rellenoFuerte }
            // Sin imagen: el icono de la app grande y tenue
            Image {
              visible: vista.fuenteFondo === ""
              anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
              width: 64; height: 64
              sourceSize: Qt.size(128, 128)
              source: vista.ultima ? vista.lateral.iconoGris([vista.ultima.icono, vista.ultima.id]) : ""
              opacity: 0.18
            }
            Repeater {
              model: vista.fuenteFondo !== "" ? [vista.fuenteFondo] : []
              AnimatedImage {
                required property string modelData
                anchors.fill: parent
                source: modelData
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                // Solo se mueve mientras se ve
                property bool debe: vista.activa
                K.Reanimador { activo: parent.debe }
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal) } }
              }
            }
            // Funde el fondo con el vidrio de abajo
            Rectangle {
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
              height: 44
              gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.35) }
              }
            }
            // Clic en cualquier parte del banner (o en el lapicito) para cambiarlo
            function cambiarFondo() { vista.lateral.cerrarVista(); imagenes.cambiar(vista.lugarFondo, "Fondo de " + vista.nombreApp) }
            MouseArea {
              id: areaFondo
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: fondo.cambiarFondo()
            }
            Lapiz {
              anchors { right: parent.right; top: parent.top; margins: 8 }
              mostrar: true
              opacity: areaFondo.containsMouse ? 1 : 0.7
              onPulsado: fondo.cambiarFondo()
            }
          }

          Column {
            id: columna
            opacity: vista.visibilidad
            x: 16; y: fondo.height - 30
            width: parent.width - 32
            spacing: 10

            // ---- Foto y nombre ----
            Item {
              width: parent.width; height: 60
              Item {
                id: avatar
                width: 60; height: 60
                Rectangle { anchors.fill: parent; anchors.margins: -3; radius: width / 2; color: vista.lateral.colorVidrio }
                Rectangle { anchors.fill: parent; radius: width / 2; color: K.Estilo.rellenoFuerte }
                Rectangle { id: mascaraAvatar; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
                Repeater {
                  model: vista.fuenteAvatar !== "" ? [vista.fuenteAvatar] : []
                  AnimatedImage {
                    required property string modelData
                    anchors.fill: parent
                    source: modelData
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    property bool debe: vista.activa
                    K.Reanimador { activo: parent.debe }
                    layer.enabled: true
                    layer.effect: MultiEffect { maskEnabled: true; maskSource: mascaraAvatar }
                  }
                }
                function cambiarFoto() { vista.lateral.cerrarVista(); imagenes.cambiar(vista.lugarPerfil + "-avatar", "Tu foto en " + vista.nombreApp) }
                MouseArea {
                  id: areaAvatar
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: avatar.cambiarFoto()
                }
                Lapiz {
                  x: parent.width - width + 4; y: -4
                  mostrar: areaAvatar.containsMouse
                  onPulsado: avatar.cambiarFoto()
                }
              }
              Column {
                anchors { bottom: avatar.bottom; left: avatar.right; leftMargin: 12 }
                width: columna.width - avatar.width - 12
                spacing: 1
                Texto { width: parent.width; text: vista.nombreApp; font.pixelSize: 15; font.bold: true }
                Texto {
                  width: parent.width
                  color: K.Estilo.textoTenue; font.pixelSize: 11
                  text: {
                    if (vista.tipo === "spotify") return vista.hayMusica ? (vista.reproductor.isPlaying ? "Escuchando" : "En pausa") : "Nada sonando"
                    if (vista.tipo === "discord" || vista.tipo === "whatsapp")
                      return vista.sinLeer > 0 ? vista.sinLeer + " sin leer" : "Sin mensajes nuevos"
                    var n = vista.ultima ? vista.ultima.ventanas.length : 0
                    return n === 1 ? "1 ventana" : n + " ventanas"
                  }
                }
              }
            }

            // ---- Spotify: canción, avance y controles ----
            Column {
              visible: vista.hayMusica
              width: parent.width
              spacing: 6
              Texto { width: parent.width; text: vista.hayMusica ? vista.reproductor.trackTitle : ""; font.bold: true }
              Texto { width: parent.width; text: vista.hayMusica ? (vista.reproductor.trackArtist || "") : ""; color: K.Estilo.textoTenue; font.pixelSize: 12 }
              // Avance (se actualiza cada segundo solo mientras se ve y suena)
              Timer {
                running: vista.activa && vista.hayMusica && vista.reproductor.isPlaying
                interval: 1000; repeat: true
                onTriggered: vista.reproductor.positionChanged()
              }
              Item {
                width: parent.width; height: 14
                Rectangle {
                  id: pista
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width; height: 4; radius: 2
                  color: K.Estilo.barraPista
                  Rectangle {
                    height: parent.height; radius: 2
                    color: K.Estilo.activo
                    width: vista.hayMusica && vista.reproductor.length > 0
                           ? parent.width * Math.min(1, vista.reproductor.position / vista.reproductor.length) : 0
                  }
                }
              }
              Item {
                width: parent.width; height: 32
                Texto { anchors.verticalCenter: parent.verticalCenter; text: vista.hayMusica ? vista.tiempo(vista.reproductor.position) : ""; color: K.Estilo.textoApagado; font.pixelSize: 10 }
                Row {
                  anchors.centerIn: parent
                  spacing: 8
                  K.Boton { tam: 30; tamIcono: 15; glifo: "\u{F04AE}"; onPulsado: vista.reproductor.previous() }
                  K.Boton { tam: 32; tamIcono: 16; lleno: true; glifo: vista.hayMusica && vista.reproductor.isPlaying ? "\u{F03E4}" : "\u{F040A}"; onPulsado: vista.reproductor.togglePlaying() }
                  K.Boton { tam: 30; tamIcono: 15; glifo: "\u{F04AD}"; onPulsado: vista.reproductor.next() }
                }
                Texto { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: vista.hayMusica ? vista.tiempo(vista.reproductor.length) : ""; color: K.Estilo.textoApagado; font.pixelSize: 10 }
              }
            }

            // ---- Discord: dónde estás ----
            Texto {
              visible: vista.tipo === "discord" && text !== ""
              width: parent.width
              color: K.Estilo.textoTenue; font.pixelSize: 12
              text: {
                var partes = vista.tituloVentana.split("|")
                return partes.length > 1 ? "En  " + partes.slice(1).join("|").trim() : ""
              }
            }
            // ---- Claude: la conversación abierta ----
            Texto {
              visible: vista.tipo === "claude" && text !== ""
              width: parent.width
              wrapMode: Text.WordWrap; maximumLineCount: 2
              font.pixelSize: 12
              text: vista.tituloVentana.replace(/^[^\w¿¡(]+/, "")
            }

            // ---- Últimas notificaciones de la app ----
            Repeater {
              model: vista.avisosApp
              Rectangle {
                required property var modelData
                width: columna.width; height: 38; radius: 12
                color: K.Estilo.rellenoSuave
                Column {
                  anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                  Texto { width: parent.width; text: modelData.summary || ""; font.pixelSize: 12 }
                  Texto {
                    width: parent.width
                    visible: text !== ""
                    // Chrome pone el sitio en la primera línea ("web.whatsapp.com"): se quita
                    text: String(modelData.body || "").replace(/^\s*<a [^>]*>[^<]*<\/a>\s*/i, "").replace(/<[^>]+>/g, "").replace(/^\s*[a-z0-9.-]+\.(com|net|org|app|gg)(:\d+)?\s*/i, "").replace(/\s+/g, " ")
                    color: K.Estilo.textoTenue; font.pixelSize: 10
                  }
                }
              }
            }

            // ---- Ventanas: miniatura en vivo, clic para ir, equis para cerrar ----
            Grid {
              id: rejilla
              readonly property int n: vista.ultima ? Math.min(4, vista.ultima.ventanas.length) : 0
              columns: n > 1 ? 2 : 1
              spacing: 8
              width: parent.width
              Repeater {
                model: rejilla.n
                Item {
                  id: mini
                  required property int index
                  readonly property var toplevel: vista.ultima ? vista.ultima.ventanas[index] : null
                  readonly property string titulo: toplevel ? String(toplevel.title || "") : ""
                  readonly property int escritorio: vista.ultima && vista.ultima.escritorios ? vista.ultima.escritorios[index] : -1
                  width: rejilla.n > 1 ? (rejilla.width - rejilla.spacing) / 2 : rejilla.width
                  height: cuadro.height + 20
                  Rectangle {
                    id: cuadro
                    width: parent.width; height: rejilla.n > 1 ? 82 : 150
                    radius: 12
                    color: K.Estilo.rellenoSuave
                    border.width: rejilla.n > 1 && vista.elegida === mini.index ? 2 : 0
                    border.color: K.Estilo.rellenoFuerte
                    Rectangle { id: mascaraMini; anchors.fill: parent; anchors.margins: 2; radius: 10; visible: false; layer.enabled: true }
                    ScreencopyView {
                      anchors.fill: parent; anchors.margins: 2
                      captureSource: vista.activa ? mini.toplevel : null
                      live: vista.activa
                      paintCursor: false
                      constraintSize: Qt.size(width * 2, height * 2)
                      layer.enabled: true
                      layer.effect: MultiEffect { maskEnabled: true; maskSource: mascaraMini }
                    }
                    Rectangle {
                      anchors.fill: parent; radius: 12
                      color: areaMini.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                    }
                    MouseArea {
                      id: areaMini
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onContainsMouseChanged: if (containsMouse) vista.elegida = mini.index
                      onClicked: { vista.lateral.irA(vista.ultima.direcciones[mini.index]); vista.lateral.cerrarVista() }
                    }
                    K.Boton {
                      anchors { right: parent.right; top: parent.top; margins: 4 }
                      tam: 24; tamIcono: 13
                      glifo: "\u{F0156}"
                      opacity: areaMini.containsMouse || hovered ? 1 : 0
                      property bool hovered: false
                      Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
                      Rectangle { z: -1; anchors.fill: parent; radius: width / 2; color: Qt.rgba(0, 0, 0, 0.55) }
                      HoverHandler { onHoveredChanged: parent.hovered = hovered }
                      onPulsado: if (mini.toplevel) mini.toplevel.close()
                    }
                  }
                  Texto {
                    anchors { left: parent.left; right: etiquetaEsc.left; rightMargin: 6; top: cuadro.bottom; topMargin: 4 }
                    text: mini.titulo
                    font.pixelSize: 11
                  }
                  Texto {
                    id: etiquetaEsc
                    anchors { right: parent.right; top: cuadro.bottom; topMargin: 4 }
                    text: mini.escritorio > 0 ? String(mini.escritorio) : (mini.escritorio < -1 ? "Min." : "")
                    color: K.Estilo.textoApagado; font.pixelSize: 10
                  }
                }
              }
            }

            // ---- Accesos rápidos de la app ----
            Flow {
              visible: vista.accesos.length > 0
              width: parent.width
              spacing: 6
              Repeater {
                model: vista.accesos
                Rectangle {
                  required property var modelData
                  height: 28; radius: 14
                  width: filaAcceso.implicitWidth + 20
                  color: areaAcceso.containsMouse ? K.Estilo.rellenoFuerte : K.Estilo.rellenoSuave
                  Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
                  Row {
                    id: filaAcceso
                    anchors.centerIn: parent
                    spacing: 6
                    K.Icono { glifo: modelData[0]; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                    Texto { text: modelData[1]; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                  }
                  MouseArea {
                    id: areaAcceso
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { vista.abrirWeb(modelData[2]); vista.lateral.cerrarVista() }
                  }
                }
              }
            }

            // ---- Sonido de la app ----
            Item {
              visible: vista.haySonido
              width: parent.width; height: 28
              K.Boton {
                id: botonMudo
                anchors.verticalCenter: parent.verticalCenter
                tam: 28; tamIcono: 15
                glifo: vista.mudo ? "\u{F075F}" : (vista.volumen < 0.34 ? "\u{F057F}" : (vista.volumen < 0.67 ? "\u{F0580}" : "\u{F057E}"))
                onPulsado: vista.alternarMudo()
              }
              Rectangle {
                id: pistaVol
                anchors { left: botonMudo.right; leftMargin: 8; right: textoVol.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                height: 6; radius: 3
                color: K.Estilo.barraPista
                Rectangle {
                  height: parent.height; radius: 3
                  width: parent.width * Math.min(1, vista.volumen)
                  color: vista.mudo ? K.Estilo.textoApagado : K.Estilo.activo
                }
                MouseArea {
                  anchors.fill: parent; anchors.margins: -8
                  cursorShape: Qt.PointingHandCursor
                  function poner(x) { vista.ponerVolumen((x - 8) / pistaVol.width) }
                  onPressed: (m) => poner(m.x)
                  onPositionChanged: (m) => { if (pressed) poner(m.x) }
                }
              }
              Texto {
                id: textoVol
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 64; horizontalAlignment: Text.AlignRight
                text: vista.esWeb ? "Chrome " + Math.round(vista.volumen * 100) + "%" : Math.round(vista.volumen * 100) + "%"
                color: K.Estilo.textoApagado; font.pixelSize: 10
              }
            }

            // ---- Mover a otro escritorio ----
            Row {
              visible: vista.ultima && vista.ultima.ventanas.length > 0
              spacing: 4
              Texto {
                anchors.verticalCenter: parent.verticalCenter
                text: "Mover a"; color: K.Estilo.textoTenue; font.pixelSize: 11
                width: 52
              }
              Repeater {
                model: 5
                Rectangle {
                  required property int index
                  readonly property bool aqui: vista.ultima && vista.ultima.escritorios && vista.ultima.escritorios[Math.min(vista.elegida, vista.ultima.escritorios.length - 1)] === index + 1
                  width: 26; height: 26; radius: 13
                  color: aqui ? K.Estilo.activo : (areaEsc.containsMouse ? K.Estilo.rellenoFuerte : K.Estilo.rellenoSuave)
                  Texto { anchors.centerIn: parent; text: String(index + 1); font.pixelSize: 11; color: parent.aqui ? K.Estilo.sobreActivo : K.Estilo.texto }
                  MouseArea { id: areaEsc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: vista.moverA(index + 1) }
                }
              }
            }

            // ---- Consumo y acciones ----
            Item {
              width: parent.width; height: 30
              Texto {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter; right: acciones.left; rightMargin: 6 }
                visible: vista.memoria > 0
                text: (vista.esWeb ? "Chrome: " : "") + vista.textoMemoria(vista.memoria) + " · " + vista.procesador + "% CPU"
                color: K.Estilo.textoApagado; font.pixelSize: 10
              }
              Row {
                id: acciones
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 2
                K.Boton { tam: 28; tamIcono: 15; glifo: "\u{F0415}"; ayuda: "Nueva ventana"; onPulsado: { vista.nuevaVentana(); vista.lateral.cerrarVista() } }
                K.Boton { tam: 28; tamIcono: 15; glifo: "\u{F0450}"; ayuda: "Reiniciar"; onPulsado: vista.reiniciar() }
                K.Boton { tam: 28; tamIcono: 15; glifo: "\u{F05AD}"; ayuda: "Cerrar todas"; onPulsado: vista.cerrarTodas() }
              }
            }
          }
        }
      }
    }
  }
}
