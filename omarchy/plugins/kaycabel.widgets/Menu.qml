import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Menú de personalización (botón de arriba de la barra lateral izquierda).
// Copia el menú de escritorio de end4-pC (pctrade, GPL-3.0): carrusel de
// fondos arriba y debajo Fondo y estilo, Widgets, DropShelf, Fondo animado y
// Ajustes. Adaptado al estilo de este escritorio: vidrio gris, sin bordes,
// íconos Material Design de la fuente Nerd (los mismos símbolos que usa end4-pC:
// format_paint, widgets, stacks/layers, video_template, settings).
// No existe mientras está cerrado (Loader): cerrado no gasta nada.
Item {
  id: menu
  required property var w

  readonly property color vidrio: K.Estilo.vidrio
  readonly property color texto: Commons.Color.foreground
  readonly property color tenue: w.textoTenue
  readonly property string home: Quickshell.env("HOME")
  readonly property string carpetaFondos: home + "/Pictures/Fondos"

  // ---- Fondos para el carrusel: el actual primero y luego todos al azar ----
  property string fondoActual: ""
  property var todosFondos: []
  property var carrusel: []
  property var fondosNuevos: []   // los agregados desde archivos salen primero
  function armarCarrusel() {
    var nuevos = fondosNuevos.filter(function(p) { return p !== fondoActual })
    var l = todosFondos.filter(function(p) { return p !== fondoActual && nuevos.indexOf(p) < 0 })
    for (var i = l.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1))
      var t = l[i]; l[i] = l[j]; l[j] = t
    }
    l = nuevos.concat(l.slice(0, 60))   // la lista crea solo las miniaturas que se ven
    if (fondoActual !== "" && /\.(jpe?g|png|webp)$/i.test(fondoActual)) l.unshift(fondoActual)
    carrusel = l
  }
  Process {
    id: leerFondos
    command: ["sh", "-c", "readlink -f \"$HOME/.local/state/omarchy/current/background\"; echo ---; find \"$HOME/Pictures/Fondos\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) -not -path '*/intros/*' | head -400; echo ---; while IFS= read -r f; do [ -f \"$f\" ] && echo \"$f\"; done < \"$HOME/.local/state/kaycabel-widgets/fondos-nuevos.txt\" 2>/dev/null"]
    stdout: StdioCollector {
      onStreamFinished: {
        var partes = String(text).split("---\n")
        menu.fondoActual = (partes[0] || "").trim()
        menu.todosFondos = (partes[1] || "").split("\n").filter(function(s) { return s.length > 0 && s.length < 1000 })
        menu.fondosNuevos = (partes[2] || "").split("\n").filter(function(s) { return s.length > 0 && s.length < 1000 })
        menu.armarCarrusel()
      }
    }
  }

  // ---- Temas de Omarchy (para el submenú Fondo y estilo) ----
  property var temas: []
  property string temaActual: ""
  Process {
    id: leerTemas
    command: ["sh", "-c", "omarchy theme current; echo ---; omarchy theme list"]
    stdout: StdioCollector {
      onStreamFinished: {
        var partes = String(text).split("---\n")
        menu.temaActual = (partes[0] || "").trim()
        menu.temas = (partes[1] || "").split("\n").filter(function(s) { return s.length > 0 && s.length < 60 }).slice(0, 80)
      }
    }
  }

  // ---- Fondos animados (los reproduce OWE, el motor de video de Omarchy) ----
  property var videos: []          // [{ ruta, mini }]
  Process {
    id: leerVideos
    command: [Qt.resolvedUrl("videos.sh").toString().replace("file://", "")]
    stdout: StdioCollector {
      onStreamFinished: {
        var l = []
        String(text).split("\n").forEach(function(r) {
          var p = r.split("|")
          if (p.length === 2 && p[0].charAt(0) === "/" && p[0].length < 1000) l.push({ ruta: p[0], mini: p[1] })
        })
        menu.videos = l
      }
    }
  }
  // Ajustes de ahorro de OWE (~/.config/owe/config.toml)
  property var owe: ({ fullscreen: true, ventanas: false, bateria: "play" })
  property bool oweConfigExiste: false
  Process {
    id: leerOwe
    command: ["sh", "-c", "test -f \"$HOME/.config/owe/config.toml\" && echo si || echo no; owe config"]
    stdout: StdioCollector {
      onStreamFinished: {
        var t = String(text)
        menu.oweConfigExiste = t.indexOf("si") === 0
        try {
          var j = JSON.parse(t.slice(t.indexOf("{")))
          menu.owe = { fullscreen: j.pause_fullscreen !== false, ventanas: j.pause_occupied_workspace === true, bateria: String(j.battery_mode || "play") }
        } catch (e) {}
      }
    }
  }
  function guardarOwe(o) {
    menu.owe = o
    menu.oweConfigExiste = true
    var modo = ["play", "pause", "poster"].indexOf(o.bateria) >= 0 ? o.bateria : "poster"
    var toml = "# Escrito por el menú de personalización (kaycabel.widgets).\n"
      + "# Ejemplo completo: /usr/share/doc/owe/config.toml.example\n"
      + "[pause]\n"
      + "fullscreen = " + (o.fullscreen ? "true" : "false") + "\n"
      + "occupied_workspace = " + (o.ventanas ? "true" : "false") + "\n"
      + "battery_poster = " + (modo === "poster" ? "true" : "false") + "\n"
      + "battery_mode = \"" + modo + "\"\n"
      + "blocklist = [\"steam\", \"osu!\"]\n"
    ejecutar(["sh", "-c", "mkdir -p \"$HOME/.config/owe\" && f=\"$HOME/.config/owe/config.toml\" && { [ -f \"$f\" ] && cp \"$f\" \"$f.bak-$(date +%Y%m%d-%H%M%S)\"; printf '%s' \"$1\" > \"$f\"; } && owe reload-config", "sh", toml])
  }
  // Recordar el último fondo fijo para poder volver a él
  // ---- Qué se ve en la barra lateral (lo lee kaycabel.bar/Lateral.qml) ----
  readonly property string archivoLateral: home + "/.local/state/kaycabel-lateral/ajustes.json"
  property var ocultosLateral: ({})
  FileView {
    id: ajustesLateral
    path: menu.archivoLateral
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try { var d = JSON.parse(text()); menu.ocultosLateral = d && d.ocultos ? d.ocultos : ({}) } catch (e) {}
    }
  }
  function ponerOcultoLateral(clave, oculto) {
    var o = Object.assign({}, ocultosLateral)
    if (oculto) o[clave] = true; else delete o[clave]
    ocultosLateral = o
    ejecutar(["mkdir", "-p", home + "/.local/state/kaycabel-lateral"])
    ajustesLateral.setText(JSON.stringify({ ocultos: o }) + "\n")
  }

  FileView { id: archivoFijo; path: menu.w.carpeta + "/ultimo-fondo-fijo.txt"; printErrors: false }
  function ponerAnimado(ruta) {
    if (menu.fondoActual !== "" && /\.(jpe?g|png|webp)$/i.test(menu.fondoActual)) archivoFijo.setText(menu.fondoActual)
    // La primera vez: ahorro de batería encendido (pausa con ventanas, imagen fija con batería)
    if (!menu.oweConfigExiste) guardarOwe({ fullscreen: true, ventanas: true, bateria: "poster" })
    ponerFondo(ruta)
  }
  function volverAFijo() {
    var f = String(archivoFijo.text() || "").trim()
    if (f.charAt(0) !== "/") f = menu.home + "/Pictures/Fondos/predeterminado/1-on-pole.webp"
    ponerFondo(f)
  }

  function ejecutar(cmd) { Quickshell.execDetached(cmd) }
  function ponerFondo(ruta) {
    ejecutar(["omarchy", "theme", "bg", "set", ruta])
    w.menuAbierto = false
  }

  // Al cerrar, la ventana vive un momento más para desvanecerse (no desaparece de golpe)
  Timer { id: salidaMenu; interval: K.Estilo.suave }
  Connections {
    target: menu.w
    function onMenuAbiertoChanged() { if (!menu.w.menuAbierto) salidaMenu.restart() }
  }
  Loader {
    active: menu.w.menuAbierto || salidaMenu.running
    sourceComponent: PanelWindow {
      id: ventana
      screen: Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-menu"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: menu.w.menuAbierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      // Mientras se desvanece no atrapa clics
      mask: menu.w.menuAbierto ? null : sinClics
      Region { id: sinClics }

      property string submenu: ""    // "", "estilo" o "widgets"
      property bool buscador: false  // buscador de fondos (Buscador.qml)
      property real submenuY: 0

      Component.onCompleted: {
        leerFondos.running = true
        leerTemas.running = true
        leerOwe.running = true
        archivoFijo.reload()
      }

      // Clic fuera del menú o Esc: cerrar
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: menu.w.menuAbierto = false
      }
      Item {
        id: foco
        focus: true
        Keys.onEscapePressed: {
          if (ventana.buscador) ventana.buscador = false
          else if (ventana.submenu !== "") ventana.submenu = ""
          else menu.w.menuAbierto = false
        }
      }

      // Para que los clics dentro del menú no lo cierren
      MouseArea { x: columna.x; y: columna.y; width: columna.width; height: columna.height }

      // ================= Columna principal =================
      Column {
        id: columna
        x: 44
        y: 34
        width: 330
        spacing: 6
        transformOrigin: Item.TopLeft
        opacity: 0
        scale: 0.96
        Component.onCompleted: {
          opacity = Qt.binding(function() { return menu.w.menuAbierto ? 1 : 0 })
          scale = Qt.binding(function() { return menu.w.menuAbierto ? 1 : 0.96 })
        }
        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: K.Estilo.curva } }
        Behavior on scale { NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

        // ---- Carrusel de fondos ----
        Rectangle {
          width: parent.width
          height: 168
          radius: 22
          color: menu.vidrio

          Item {
            id: caja
            anchors.fill: parent
            anchors.margins: 9
            clip: true

            Texto {
              anchors.centerIn: parent
              visible: menu.carrusel.length === 0
              text: "Buscando fondos…"
              color: menu.tenue
            }

            ListView {
              id: lista
              anchors.fill: parent
              orientation: ListView.Horizontal
              spacing: 6
              model: menu.carrusel
              boundsBehavior: Flickable.StopAtBounds
              // La miniatura actual (la grande) siempre queda a la izquierda;
              // la rueda avanza o retrocede una y la lista se desliza sola.
              highlightRangeMode: ListView.StrictlyEnforceRange
              preferredHighlightBegin: 0
              preferredHighlightEnd: width * 0.52
              highlightMoveDuration: K.Estilo.dur(K.Estilo.suave)
              cacheBuffer: 200
              property int sobre: -1
              property bool rodando: false
              readonly property int foco: sobre >= 0 && !rodando ? sobre : currentIndex
              function ancho(d) {
                if (d === 0) return width * 0.52
                if (Math.abs(d) === 1) return width * 0.30
                return width * 0.12
              }
              Timer { id: finRueda; interval: 450; onTriggered: lista.rodando = false }

              WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function(ev) {
                  lista.rodando = true
                  lista.sobre = -1
                  finRueda.restart()
                  if (ev.angleDelta.y < 0 || ev.angleDelta.x < 0) lista.incrementCurrentIndex()
                  else lista.decrementCurrentIndex()
                }
              }

              delegate: Item {
                id: mini
                required property string modelData
                required property int index
                width: lista.ancho(index - lista.foco)
                height: lista.height
                Behavior on width { NumberAnimation { duration: Style.duration(200); easing.type: K.Estilo.curva } }

                Image {
                  id: img
                  anchors.fill: parent
                  source: "file://" + mini.modelData
                  sourceSize: Qt.size(320, 300)
                  fillMode: Image.PreserveAspectCrop
                  asynchronous: true
                  visible: false
                  layer.enabled: true
                }
                Rectangle { id: msk; anchors.fill: parent; radius: 16; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: parent; source: img; maskEnabled: true; maskSource: msk; visible: img.status === Image.Ready }
                Rectangle { anchors.fill: parent; radius: 16; color: K.Estilo.rellenoSuave; visible: img.status !== Image.Ready }

                // Marca del fondo actual
                Rectangle {
                  visible: mini.modelData === menu.fondoActual
                  anchors { top: parent.top; right: parent.right; margins: 8 }
                  width: 24; height: 24; radius: 12
                  color: Qt.rgba(0.1, 0.1, 0.1, 0.65)
                  Texto { anchors.centerIn: parent; text: "\u{F012C}"; font.pixelSize: 14 }
                }

                MouseArea {
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  // Solo cuenta el movimiento real del mouse (no la lista moviéndose debajo)
                  onPositionChanged: if (!lista.rodando) lista.sobre = mini.index
                  onExited: if (lista.sobre === mini.index) lista.sobre = -1
                  onClicked: menu.ponerFondo(mini.modelData)
                }
              }
            }
          }
        }

        // ---- Opciones ----
        Repeater {
          model: [
            { icono: "\u{F027C}", nombre: "Fondo y estilo", tipo: "estilo" },
            { icono: "\u{F1355}", nombre: "Widgets", tipo: "widgets" },
            { icono: "\u{F0C03}", nombre: "Barra lateral", tipo: "lateral" },
            { icono: "\u{F09FE}", nombre: "DropShelf", tipo: "dropshelf" },
            { icono: "\u{F040B}", nombre: "Fondo animado", tipo: "animado" },
            { icono: "\u{F08BB}", nombre: "Ajustes", tipo: "ajustes" }
          ]
          Rectangle {
            id: fila
            required property var modelData
            required property int index
            readonly property bool abierta: ventana.submenu === modelData.tipo
            width: columna.width
            height: 52
            radius: index === 0 ? 18 : (index === 5 ? 18 : 10)
            color: menu.vidrio

            Rectangle {
              anchors.fill: parent
              anchors.margins: 5
              radius: fila.radius - 4
              color: filaArea.containsMouse || fila.abierta ? K.Estilo.rellenoHover : "transparent"
              Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
            }

            Row {
              anchors.verticalCenter: parent.verticalCenter
              x: 20
              spacing: 14
              opacity: fila.modelData.pronto ? 0.45 : 1
              Texto { anchors.verticalCenter: parent.verticalCenter; text: fila.modelData.icono; font.pixelSize: 18 }
              Texto { anchors.verticalCenter: parent.verticalCenter; text: fila.modelData.nombre; font.pixelSize: 14 }
            }
            Texto {
              anchors.verticalCenter: parent.verticalCenter
              anchors.right: parent.right
              anchors.rightMargin: 18
              text: fila.modelData.pronto ? "Pronto" : "\u{F0142}"
              color: menu.tenue
              font.pixelSize: fila.modelData.pronto ? 11 : 16
              opacity: fila.modelData.pronto ? 0.8 : 0.6
            }

            MouseArea {
              id: filaArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: fila.modelData.pronto ? Qt.ArrowCursor : Qt.PointingHandCursor
              onEntered: {
                var t = fila.modelData.tipo
                if (t === "estilo" || t === "widgets" || t === "animado" || t === "lateral") {
                  ventana.submenuY = columna.y + fila.y
                  ventana.submenu = t
                  if (t === "animado" && !leerVideos.running) leerVideos.running = true
                } else ventana.submenu = ""
              }
              onClicked: {
                var t = fila.modelData.tipo
                if (t === "estilo" || t === "widgets" || t === "animado" || t === "lateral") {
                  ventana.submenuY = columna.y + fila.y
                  ventana.submenu = t
                } else if (t === "dropshelf") {
                  menu.w.menuAbierto = false
                  menu.w.estanteAbierto = true
                } else if (t === "ajustes") {
                  menu.w.menuAbierto = false
                  menu.ejecutar(["omarchy-shell", "-q", "shell", "toggle", "omarchy.menu", "{\"menu\":\"root\"}"])
                }
              }
            }
          }
        }
      }

      // ================= Submenú =================
      Rectangle {
        id: sub
        readonly property bool mostrar: ventana.submenu !== "" && !ventana.buscador && menu.w.menuAbierto
        visible: opacity > 0.01
        x: columna.x + columna.width + 8
        y: Math.max(34, Math.min(ventana.submenuY, ventana.height - height - 12))
        width: 322
        height: (ventana.submenu === "estilo" ? subEstilo.implicitHeight : (ventana.submenu === "animado" ? subAnimado.implicitHeight : (ventana.submenu === "lateral" ? subLateral.implicitHeight : subWidgets.implicitHeight))) + 16
        radius: 20
        color: menu.vidrio
        opacity: mostrar ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
        Behavior on y { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
        MouseArea { anchors.fill: parent }

        // ---- Fondo y estilo ----
        Column {
          id: subEstilo
          visible: ventana.submenu === "estilo"
          x: 8; y: 8
          width: parent.width - 16
          spacing: 2

          K.Opcion {
            glifo: "\u{F02EF}"; nombre: "Todos mis fondos"
            onPulsado: {
              menu.w.menuAbierto = false
              menu.ejecutar(["sh", "-c", "find \"$HOME/Pictures/Fondos\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) -not -path '*/intros/*' -print0 | xargs -0 setsid -f \"$HOME/.local/bin/elegir-fondos\""])
            }
          }
          K.Opcion {
            glifo: "\u{F0EDC}"; nombre: "Agregar desde archivos"
            onPulsado: {
              menu.w.menuAbierto = false
              menu.ejecutar(["setsid", "-f", menu.home + "/.local/bin/agregar-fondos"])
            }
          }
          K.Opcion {
            glifo: "\u{F0349}"; nombre: "Buscar fondos en internet"
            onPulsado: { ventana.submenu = ""; ventana.buscador = true }
          }
          K.Opcion {
            glifo: "\u{F049F}"; nombre: "Fondo al azar"
            onPulsado: {
              var l = menu.todosFondos.filter(function(p) { return p !== menu.fondoActual })
              if (l.length) menu.ponerFondo(l[Math.floor(Math.random() * l.length)])
            }
          }
          K.Opcion {
            glifo: "\u{F024F}"; nombre: "Fondos del tema"
            onPulsado: { menu.w.menuAbierto = false; menu.ejecutar(["omarchy", "theme", "bg-switcher"]) }
          }

          Rectangle { width: parent.width; height: 1; color: K.Estilo.rellenoHover }
          Row {
            x: 12; height: 28; spacing: 10
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0E0C}"; color: menu.tenue; font.pixelSize: 14 }
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "Tema de colores"; color: menu.tenue; font.pixelSize: 12; font.bold: true }
          }
          ListView {
            id: listaTemas
            width: parent.width
            height: Math.min(contentHeight, 7 * 30)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: menu.temas
            delegate: Item {
              id: tema
              required property string modelData
              readonly property bool actual: modelData === menu.temaActual
              width: listaTemas.width
              height: 30
              Rectangle {
                anchors.fill: parent
                radius: 8
                color: temaArea.containsMouse ? K.Estilo.rellenoHover : "transparent"
              }
              Texto { x: 14; anchors.verticalCenter: parent.verticalCenter; text: tema.modelData; font.bold: tema.actual }
              Texto {
                anchors.right: parent.right; anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: tema.actual
                text: "\u{F012C}"
                font.pixelSize: 14
              }
              MouseArea {
                id: temaArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (tema.actual) return
                  menu.w.menuAbierto = false
                  menu.ejecutar(["omarchy", "theme", "set", tema.modelData])
                }
              }
            }
          }
        }

        // ---- Fondo animado ----
        Column {
          id: subAnimado
          visible: ventana.submenu === "animado"
          x: 8; y: 8
          width: parent.width - 16
          spacing: 2

          Texto {
            visible: menu.videos.length === 0
            x: 12; height: 34
            verticalAlignment: Text.AlignVCenter
            text: leerVideos.running ? "Preparando miniaturas…" : "No hay videos en ~/Videos/Fondos"
            color: menu.tenue
          }
          Flickable {
            visible: menu.videos.length > 0
            width: parent.width
            height: Math.min(rejillaVideos.implicitHeight, 3 * 78)
            contentHeight: rejillaVideos.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Grid {
              id: rejillaVideos
              columns: 2
              spacing: 6
              padding: 2
              Repeater {
                model: menu.videos
                Item {
                  id: vid
                  required property var modelData
                  readonly property bool actual: modelData.ruta === menu.fondoActual
                  width: (subAnimado.width - 10) / 2
                  height: 72
                  Image {
                    id: vimg
                    anchors.fill: parent
                    source: "file://" + vid.modelData.mini
                    sourceSize: Qt.size(240, 140)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    visible: false
                    layer.enabled: true
                  }
                  Rectangle { id: vmsk; anchors.fill: parent; radius: 12; visible: false; layer.enabled: true }
                  MultiEffect { anchors.fill: parent; source: vimg; maskEnabled: true; maskSource: vmsk; visible: vimg.status === Image.Ready }
                  Rectangle { anchors.fill: parent; radius: 12; color: K.Estilo.rellenoSuave; visible: vimg.status !== Image.Ready }
                  Rectangle {
                    anchors.fill: parent; radius: 12
                    color: "transparent"
                    border.width: vid.actual ? 2 : 0
                    border.color: K.Estilo.activo
                  }
                  Rectangle {
                    anchors { left: parent.left; bottom: parent.bottom; margins: 5 }
                    width: Math.min(parent.width - 10, nom.implicitWidth + 10); height: 18; radius: 9
                    color: Qt.rgba(0.1, 0.1, 0.1, 0.65)
                    Texto { id: nom; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.parent.width - 20); elide: Text.ElideRight; text: vid.modelData.ruta.split("/").pop().replace(/\.[^.]+$/, ""); font.pixelSize: 10 }
                  }
                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!vid.actual) menu.ponerAnimado(vid.modelData.ruta)
                  }
                }
              }
            }
          }
          K.Opcion {
            glifo: "\u{F0DCF}"; nombre: "Agregar videos…"
            onPulsado: { menu.w.menuAbierto = false; menu.ejecutar(["setsid", "-f", menu.home + "/.local/bin/agregar-video-fondo"]) }
          }
          K.Opcion {
            glifo: "\u{F02E9}"; nombre: "Volver a imagen fija"
            visible: Util.isVideoPath(menu.fondoActual) || /\.gif$/i.test(menu.fondoActual)
            onPulsado: menu.volverAFijo()
          }

          Rectangle { width: parent.width; height: 1; color: K.Estilo.rellenoHover }
          Row {
            x: 12; height: 28; spacing: 10
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0079}"; color: menu.tenue; font.pixelSize: 14 }
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "Ahorro de energía"; color: menu.tenue; font.pixelSize: 12; font.bold: true }
          }
          K.Interruptor {
            glifo: "\u{F0614}"; nombre: "Pausar si hay ventanas"
            activo: menu.owe.ventanas
            onPulsado: menu.guardarOwe({ fullscreen: menu.owe.fullscreen, ventanas: !menu.owe.ventanas, bateria: menu.owe.bateria })
          }
          K.Interruptor {
            glifo: "\u{F0293}"; nombre: "Pausar en pantalla completa"
            activo: menu.owe.fullscreen
            onPulsado: menu.guardarOwe({ fullscreen: !menu.owe.fullscreen, ventanas: menu.owe.ventanas, bateria: menu.owe.bateria })
          }
          // Con batería: imagen fija -> pausado -> en movimiento
          Item {
            width: parent.width
            height: 38
            readonly property var modos: ({ poster: "Imagen fija", pause: "Pausado", play: "En movimiento" })
            Rectangle { anchors.fill: parent; radius: 10; color: batArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent" }
            Row {
              anchors.verticalCenter: parent.verticalCenter
              x: 12; spacing: 12
              Texto { anchors.verticalCenter: parent.verticalCenter; text: "\u{F008E}"; font.pixelSize: 16 }
              Texto { anchors.verticalCenter: parent.verticalCenter; text: "Con batería"; font.pixelSize: 13 }
            }
            Rectangle {
              anchors.right: parent.right; anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              width: modoTxt.implicitWidth + 18; height: 22; radius: 11
              color: Qt.rgba(1, 1, 1, 0.12)
              Texto { id: modoTxt; anchors.centerIn: parent; text: parent.parent.modos[menu.owe.bateria] || menu.owe.bateria; font.pixelSize: 11 }
            }
            MouseArea {
              id: batArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                var orden = ["poster", "pause", "play"]
                var sig = orden[(orden.indexOf(menu.owe.bateria) + 1) % 3]
                menu.guardarOwe({ fullscreen: menu.owe.fullscreen, ventanas: menu.owe.ventanas, bateria: sig })
              }
            }
          }
        }

        // ---- Widgets ----
        Column {
          id: subWidgets
          visible: ventana.submenu === "widgets"
          x: 8; y: 8
          width: parent.width - 16
          spacing: 2

          K.Interruptor {
            glifo: menu.w.bloqueados ? "\u{F0341}" : "\u{F0FC7}"
            nombre: "Fijar posiciones"
            activo: menu.w.bloqueados
            onPulsado: menu.w.ponerBloqueo(!menu.w.bloqueados)
          }
          Rectangle { width: parent.width; height: 1; color: K.Estilo.rellenoHover }
          Repeater {
            model: [
              { clave: "reloj", nombre: "Reloj", icono: "\u{F0954}" },
              { clave: "calendario", nombre: "Calendario", icono: "\u{F00F6}" },
              { clave: "clima", nombre: "Clima", icono: "\u{F0595}" },
              { clave: "musica", nombre: "Música", icono: "\u{F075A}" },
              { clave: "recursos", nombre: "Recursos", icono: "\u{F0EE0}" },
              { clave: "notas", nombre: "Notas", icono: "\u{F0219}" },
              { clave: "pendientes", nombre: "Pendientes", icono: "\u{F0C52}" },
              { clave: "visualizador", nombre: "Visualizador", icono: "\u{F0EA2}" }
            ]
            K.Interruptor {
              required property var modelData
              glifo: modelData.icono
              nombre: modelData.nombre
              activo: !menu.w.ocultos[modelData.clave]
              onPulsado: menu.w.ponerOculto(modelData.clave, activo)
            }
          }
        }

        // ---- Barra lateral: qué se ve abajo (y las apps/canción) ----
        Column {
          id: subLateral
          visible: ventana.submenu === "lateral"
          x: 8; y: 8
          width: parent.width - 16
          spacing: 2
          K.Texto {
            x: K.Estilo.espacio.md
            text: "Lo que se ve en la barra de la izquierda"
            tono: "tenue"; font.pixelSize: K.Estilo.letra.chica
            height: 26; verticalAlignment: Text.AlignVCenter
          }
          Repeater {
            model: [
              { clave: "apps", nombre: "Apps abiertas", icono: "\u{F0BC8}" },
              { clave: "cancion", nombre: "Canción que suena", icono: "\u{F075A}" },
              { clave: "vista", nombre: "Vista previa al dejar el cursor", icono: "\u{F0E1E}" }
            ]
            K.Interruptor {
              required property var modelData
              glifo: modelData.icono; nombre: modelData.nombre
              activo: !menu.ocultosLateral[modelData.clave]
              onPulsado: menu.ponerOcultoLateral(modelData.clave, activo)
            }
          }
          Rectangle { width: parent.width; height: 1; color: K.Estilo.rellenoHover }
          K.Texto {
            x: K.Estilo.espacio.md
            text: "Burbuja de abajo"
            tono: "tenue"; font.pixelSize: K.Estilo.letra.chica
            height: 26; verticalAlignment: Text.AlignVCenter
          }
          Repeater {
            model: [
              { clave: "omarchy.tray", nombre: "Apps en segundo plano", icono: "\u{F0B8A}" },
              { clave: "superwhisper.panel", nombre: "Superwhisper (dictado)", icono: "\u{F036C}" },
              { clave: "omarchy.camera", nombre: "Cámara en uso", icono: "\u{F0100}" },
              { clave: "omarchy.keyboard-layout", nombre: "Idioma del teclado", icono: "\u{F030C}" },
              { clave: "omarchy.agents", nombre: "Agentes (Claude)", icono: "\u{F06A9}" },
              { clave: "omarchy.bluetooth", nombre: "Bluetooth", icono: "\u{F00AF}" },
              { clave: "omarchy.mv7plus", nombre: "Micrófono MV7+", icono: "\u{F036C}" },
              { clave: "omarchy.audio", nombre: "Volumen", icono: "\u{F057E}" },
              { clave: "omarchy.network", nombre: "Wi-Fi", icono: "\u{F05A9}" },
              { clave: "omarchy.monitor", nombre: "Pantallas", icono: "\u{F0379}" },
              { clave: "omarchy.power", nombre: "Batería", icono: "\u{F0079}" }
            ]
            K.Interruptor {
              required property var modelData
              glifo: modelData.icono; nombre: modelData.nombre
              activo: !menu.ocultosLateral[modelData.clave]
              onPulsado: menu.ponerOcultoLateral(modelData.clave, activo)
            }
          }
        }
      }

      // ================= Buscador de fondos =================
      Buscador {
        principal: menu
        abierto: ventana.buscador && menu.w.menuAbierto
        x: columna.x + columna.width + 8
        y: 34
        width: Math.min(760, ventana.width - x - 24)
        height: Math.min(560, ventana.height - y - 24)
        onCerrar: { ventana.buscador = false; foco.forceActiveFocus() }
      }
    }
  }
}
