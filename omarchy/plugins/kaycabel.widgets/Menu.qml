import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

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

  readonly property color vidrio: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, 0.48)
  readonly property color texto: Commons.Color.foreground
  readonly property color tenue: w.textoTenue
  readonly property string home: Quickshell.env("HOME")
  readonly property string carpetaFondos: home + "/Pictures/Fondos"

  // ---- Fondos para el carrusel: el actual y 7 al azar de ~/Pictures/Fondos ----
  property string fondoActual: ""
  property var todosFondos: []
  property var carrusel: []
  function armarCarrusel() {
    var l = todosFondos.filter(function(p) { return p !== fondoActual })
    for (var i = l.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1))
      var t = l[i]; l[i] = l[j]; l[j] = t
    }
    l = l.slice(0, 7)
    if (fondoActual !== "" && /\.(jpe?g|png|webp)$/i.test(fondoActual)) l.unshift(fondoActual)
    carrusel = l
  }
  Process {
    id: leerFondos
    command: ["sh", "-c", "readlink -f \"$HOME/.local/state/omarchy/current/background\"; echo ---; find \"$HOME/Pictures/Fondos\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) -not -path '*/intros/*' | head -400"]
    stdout: StdioCollector {
      onStreamFinished: {
        var partes = String(text).split("---\n")
        menu.fondoActual = (partes[0] || "").trim()
        menu.todosFondos = (partes[1] || "").split("\n").filter(function(s) { return s.length > 0 && s.length < 1000 })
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

  function ejecutar(cmd) { Quickshell.execDetached(cmd) }
  function ponerFondo(ruta) {
    ejecutar(["omarchy", "theme", "bg", "set", ruta])
    w.menuAbierto = false
  }

  Loader {
    active: menu.w.menuAbierto
    sourceComponent: PanelWindow {
      id: ventana
      screen: Quickshell.screens[0]
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-menu"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

      property string submenu: ""    // "", "estilo" o "widgets"
      property real submenuY: 0

      Component.onCompleted: {
        leerFondos.running = true
        leerTemas.running = true
      }

      // Clic fuera del menú o Esc: cerrar
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: menu.w.menuAbierto = false
      }
      Item {
        focus: true
        Keys.onEscapePressed: {
          if (ventana.submenu !== "") ventana.submenu = ""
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
        Component.onCompleted: { opacity = 1; scale = 1 }
        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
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
              snapMode: ListView.SnapToItem
              property int sobre: -1
              readonly property int foco: sobre >= 0 ? sobre : currentIndex
              function ancho(d) {
                if (d === 0) return width * 0.52
                if (Math.abs(d) === 1) return width * 0.30
                return width * 0.12
              }

              WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function(ev) {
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
                Behavior on width { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }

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
                Rectangle { anchors.fill: parent; radius: 16; color: Qt.rgba(1, 1, 1, 0.06); visible: img.status !== Image.Ready }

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
                  onContainsMouseChanged: lista.sobre = containsMouse ? mini.index : (lista.sobre === mini.index ? -1 : lista.sobre)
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
            { icono: "\u{F09FE}", nombre: "DropShelf", tipo: "dropshelf", pronto: true },
            { icono: "\u{F040B}", nombre: "Fondo animado", tipo: "animado", pronto: true },
            { icono: "\u{F08BB}", nombre: "Ajustes", tipo: "ajustes" }
          ]
          Rectangle {
            id: fila
            required property var modelData
            required property int index
            readonly property bool abierta: ventana.submenu === modelData.tipo
            width: columna.width
            height: 52
            radius: index === 0 ? 18 : (index === 4 ? 18 : 10)
            color: menu.vidrio

            Rectangle {
              anchors.fill: parent
              anchors.margins: 5
              radius: fila.radius - 4
              color: filaArea.containsMouse || fila.abierta ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
              Behavior on color { ColorAnimation { duration: Style.duration(120) } }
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
                if (t === "estilo" || t === "widgets") {
                  ventana.submenuY = columna.y + fila.y
                  ventana.submenu = t
                }
              }
              onClicked: {
                var t = fila.modelData.tipo
                if (t === "estilo" || t === "widgets") {
                  ventana.submenuY = columna.y + fila.y
                  ventana.submenu = t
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
        visible: ventana.submenu !== ""
        x: columna.x + columna.width + 8
        y: Math.max(34, Math.min(ventana.submenuY, ventana.height - height - 12))
        width: 270
        height: (ventana.submenu === "estilo" ? subEstilo.implicitHeight : subWidgets.implicitHeight) + 16
        radius: 20
        color: menu.vidrio
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent }

        // ---- Fondo y estilo ----
        Column {
          id: subEstilo
          visible: ventana.submenu === "estilo"
          x: 8; y: 8
          width: parent.width - 16
          spacing: 2

          OpcionSub {
            icono: "\u{F02EF}"; nombre: "Todos mis fondos"
            onPulsado: {
              menu.w.menuAbierto = false
              menu.ejecutar(["sh", "-c", "find \"$HOME/Pictures/Fondos\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) -not -path '*/intros/*' -print0 | xargs -0 setsid -f \"$HOME/.local/bin/elegir-fondos\""])
            }
          }
          OpcionSub {
            icono: "\u{F049F}"; nombre: "Fondo al azar"
            onPulsado: {
              var l = menu.todosFondos.filter(function(p) { return p !== menu.fondoActual })
              if (l.length) menu.ponerFondo(l[Math.floor(Math.random() * l.length)])
            }
          }
          OpcionSub {
            icono: "\u{F024F}"; nombre: "Fondos del tema"
            onPulsado: { menu.w.menuAbierto = false; menu.ejecutar(["omarchy", "theme", "bg-switcher"]) }
          }

          Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.10) }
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
                color: temaArea.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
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

        // ---- Widgets ----
        Column {
          id: subWidgets
          visible: ventana.submenu === "widgets"
          x: 8; y: 8
          width: parent.width - 16
          spacing: 2

          Interruptor {
            icono: menu.w.bloqueados ? "\u{F0341}" : "\u{F0FC7}"
            nombre: "Fijar posiciones"
            activo: menu.w.bloqueados
            onPulsado: menu.w.ponerBloqueo(!menu.w.bloqueados)
          }
          Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.10) }
          Repeater {
            model: [
              { clave: "reloj", nombre: "Reloj", icono: "\u{F0954}" },
              { clave: "calendario", nombre: "Calendario", icono: "\u{F00F6}" },
              { clave: "clima", nombre: "Clima", icono: "\u{F0595}" },
              { clave: "musica", nombre: "Música", icono: "\u{F075A}" },
              { clave: "recursos", nombre: "Recursos", icono: "\u{F0EE0}" },
              { clave: "notas", nombre: "Notas", icono: "\u{F0219}" },
              { clave: "pendientes", nombre: "Pendientes", icono: "\u{F0C52}" }
            ]
            Interruptor {
              required property var modelData
              icono: modelData.icono
              nombre: modelData.nombre
              activo: !menu.w.ocultos[modelData.clave]
              onPulsado: menu.w.ponerOculto(modelData.clave, activo)
            }
          }
        }
      }
    }
  }

  // ---- Piezas del menú ----
  component OpcionSub: Item {
    id: op
    property string icono: ""
    property string nombre: ""
    signal pulsado()
    width: parent ? parent.width : 200
    height: 38
    Rectangle { anchors.fill: parent; radius: 10; color: opArea.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent" }
    Row {
      anchors.verticalCenter: parent.verticalCenter
      x: 12; spacing: 12
      Texto { anchors.verticalCenter: parent.verticalCenter; text: op.icono; font.pixelSize: 16 }
      Texto { anchors.verticalCenter: parent.verticalCenter; text: op.nombre; font.pixelSize: 13 }
    }
    MouseArea { id: opArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: op.pulsado() }
  }

  component Interruptor: Item {
    id: sw
    property string icono: ""
    property string nombre: ""
    property bool activo: false
    signal pulsado()
    width: parent ? parent.width : 200
    height: 38
    Rectangle { anchors.fill: parent; radius: 10; color: swArea.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent" }
    Row {
      anchors.verticalCenter: parent.verticalCenter
      x: 12; spacing: 12
      Texto { anchors.verticalCenter: parent.verticalCenter; text: sw.icono; font.pixelSize: 16; color: sw.activo ? menu.texto : menu.tenue }
      Texto { anchors.verticalCenter: parent.verticalCenter; text: sw.nombre; font.pixelSize: 13; color: sw.activo ? menu.texto : menu.tenue }
    }
    // Interruptor gris claro
    Rectangle {
      anchors.right: parent.right; anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      width: 34; height: 18; radius: 9
      color: sw.activo ? Qt.rgba(0.88, 0.88, 0.88, 1) : Qt.rgba(1, 1, 1, 0.14)
      Behavior on color { ColorAnimation { duration: Style.duration(140) } }
      Rectangle {
        width: 14; height: 14; radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: sw.activo ? parent.width - width - 2 : 2
        color: sw.activo ? "#1a1a1a" : Qt.rgba(1, 1, 1, 0.7)
        Behavior on x { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
      }
    }
    MouseArea { id: swArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sw.pulsado() }
  }
}
