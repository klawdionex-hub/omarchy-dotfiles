import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// DropShelf: bandeja flotante para juntar archivos y soltarlos en otra app.
// Arrastra archivos (desde Folio, el navegador, etc.) sobre la bandeja; luego
// arrástralos desde la bandeja hacia donde los necesites. Los archivos no se
// copian ni se mueven: la bandeja solo recuerda sus rutas.
// Idea de end4-pC (pctrade, GPL-3.0), adaptada al estilo de este escritorio.
// No existe mientras está cerrada (Loader).
Item {
  id: estante
  required property var w

  readonly property color vidrio: K.Estilo.vidrio
  readonly property int maximo: 30

  // Rutas guardadas (sobreviven a un reinicio del shell)
  property var items: []
  FileView {
    id: archivo
    path: estante.w.carpeta + "/dropshelf.json"
    printErrors: false
    onLoaded: {
      try {
        var d = JSON.parse(archivo.text())
        estante.items = d.filter(function(p) { return typeof p === "string" && p.charAt(0) === "/" && p.length < 2000 }).slice(0, estante.maximo)
      } catch (e) {}
    }
  }
  // Posición en pantalla (se arrastra desde el encabezado y se recuerda)
  property int posX: 44
  property int posY: 34
  FileView {
    id: archivoPos
    path: estante.w.carpeta + "/dropshelf-posicion.json"
    printErrors: false
    onLoaded: {
      try {
        var d = JSON.parse(archivoPos.text())
        if (typeof d.x === "number") estante.posX = d.x
        if (typeof d.y === "number") estante.posY = d.y
      } catch (e) {}
    }
  }
  function guardarPos() { archivoPos.setText(JSON.stringify({ x: estante.posX, y: estante.posY }) + "\n") }

  function guardar(l) {
    estante.items = l
    archivo.setText(JSON.stringify(l, null, 2) + "\n")
  }
  function agregar(urls) {
    var l = items.slice()
    for (var i = 0; i < urls.length; i++) {
      var u = String(urls[i])
      if (u.indexOf("file://") !== 0) continue
      var p = decodeURIComponent(u.slice(7))
      if (p.length && l.indexOf(p) === -1 && l.length < maximo) l.push(p)
    }
    guardar(l)
  }
  function quitar(i) { var l = items.slice(); l.splice(i, 1); guardar(l) }
  function urlDe(p) { return "file://" + encodeURI(p) }
  function esImagen(p) { return /\.(png|jpe?g|webp|gif|bmp)$/i.test(p) }
  function iconoDe(p) {
    if (/\.(mp4|mkv|webm|mov|avi)$/i.test(p)) return "\u{F0567}"   // video
    if (/\.(mp3|flac|ogg|wav|m4a)$/i.test(p)) return "\u{F0388}"   // música
    if (/\.pdf$/i.test(p)) return "\u{F0226}"                       // pdf
    if (/\.(zip|tar|gz|7z|rar|xz)$/i.test(p)) return "\u{F05C4}"    // archivo comprimido
    if (/\.(txt|md|doc|docx|odt)$/i.test(p)) return "\u{F0219}"     // documento
    return "\u{F0214}"                                               // archivo
  }
  // Copia todas las rutas al portapapeles como archivos (para pegarlas en Folio, etc.)
  function copiarTodo() {
    if (!items.length) return
    Quickshell.execDetached(["sh", "-c", "printf '%s\\r\\n' \"$@\" | wl-copy --type text/uri-list", "sh"].concat(items.map(urlDe)))
  }

  Timer { id: salidaEstante; interval: K.Estilo.suave }
  Connections {
    target: estante.w
    function onEstanteAbiertoChanged() { if (!estante.w.estanteAbierto) salidaEstante.restart() }
  }
  Loader {
    active: estante.w.estanteAbierto || salidaEstante.running
    sourceComponent: PanelWindow {
      id: ventana
      screen: Quickshell.screens[0]
      // Capa a pantalla completa y transparente: la tarjeta se mueve DENTRO de ella
      // (mover la ventana entera iba con retraso y la hacía saltar al arrastrar).
      // Solo la tarjeta recibe el mouse; el resto de la pantalla queda libre.
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      mask: Region { item: estante.w.estanteAbierto ? tarjeta : null }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-dropshelf"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      Item {
      id: tarjeta
      x: Math.max(0, Math.min(ventana.width - width, estante.posX))
      y: Math.max(0, Math.min(ventana.height - height, estante.posY))
      width: 330
      height: cuerpo.implicitHeight + 24
      // Toda la tarjeta (fondo y contenido) aparece y se va con fundido
      opacity: 0
      scale: 0.96
      transformOrigin: Item.TopLeft
      Component.onCompleted: {
        opacity = Qt.binding(function() { return estante.w.estanteAbierto ? 1 : 0 })
        scale = Qt.binding(function() { return estante.w.estanteAbierto ? 1 : 0.96 })
      }
      Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: K.Estilo.curva } }
      Behavior on scale { NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

      Rectangle {
        id: fondo
        anchors.fill: parent
        radius: 22
        color: estante.vidrio
        // Resaltado cuando traes archivos encima
        Rectangle {
          anchors.fill: parent
          radius: parent.radius
          color: Qt.rgba(1, 1, 1, zonaSoltar.containsDrag ? 0.10 : 0)
          Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
        }
      }

      DropArea {
        id: zonaSoltar
        anchors.fill: parent
        keys: ["text/uri-list"]
        onEntered: function(drag) { drag.accepted = drag.hasUrls }
        onDropped: function(drop) {
          if (!drop.hasUrls) { drop.accepted = false; return }
          estante.agregar(drop.urls)
          drop.acceptProposedAction()
        }
      }

      Column {
        id: cuerpo
        x: 14; y: 12
        width: parent.width - 28
        spacing: 10

        // Encabezado (agárralo para mover la bandeja)
        Item {
          width: parent.width
          height: 26
          MouseArea {
            id: asa
            anchors.fill: parent
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property point inicioMouse
            property point inicioPos
            // Coordenadas de la capa completa: fijas aunque la tarjeta se mueva
            onPressed: function(m) {
              inicioMouse = asa.mapToItem(null, m.x, m.y)
              inicioPos = Qt.point(tarjeta.x, tarjeta.y)
            }
            onPositionChanged: function(m) {
              if (!pressed) return
              var p = asa.mapToItem(null, m.x, m.y)
              estante.posX = Math.round(Math.max(0, Math.min(ventana.width - tarjeta.width, inicioPos.x + p.x - inicioMouse.x)))
              estante.posY = Math.round(Math.max(0, Math.min(ventana.height - tarjeta.height, inicioPos.y + p.y - inicioMouse.y)))
            }
            onReleased: estante.guardarPos()
            onDoubleClicked: { estante.posX = 44; estante.posY = 34; estante.guardarPos() }
          }
          Row {
            anchors.verticalCenter: parent.verticalCenter
            x: 4; spacing: 10
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "\u{F09FE}"; font.pixelSize: 16 }
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "DropShelf"; font.pixelSize: 14; font.bold: true }
            Texto {
              anchors.verticalCenter: parent.verticalCenter
              visible: estante.items.length > 0
              text: estante.items.length
              color: estante.w.textoTenue
            }
          }
          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            K.Boton { tam: 26; tamIcono: 14; glifo: "\u{F018F}"; ayuda: "Copiar todo"; visible: estante.items.length > 0; onPulsado: estante.copiarTodo() }
            K.Boton { tam: 26; tamIcono: 14; glifo: "\u{F0A7A}"; ayuda: "Vaciar"; visible: estante.items.length > 0; onPulsado: estante.guardar([]) }
            K.Boton { tam: 26; tamIcono: 14; glifo: "\u{F0156}"; ayuda: "Cerrar"; onPulsado: estante.w.estanteAbierto = false }
          }
        }

        // Vacía: instrucciones
        Item {
          visible: estante.items.length === 0
          width: parent.width
          height: 110
          Rectangle {
            anchors.fill: parent
            radius: 16
            color: "transparent"
            border.width: 1.5
            border.color: Qt.rgba(1, 1, 1, zonaSoltar.containsDrag ? 0.5 : 0.18)
          }
          Column {
            anchors.centerIn: parent
            spacing: 6
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{F0120}"; font.pixelSize: 28; color: estante.w.textoTenue }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "Suelta archivos aquí"; font.pixelSize: 13 }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "y luego arrástralos a otra app"; color: estante.w.textoTenue; font.pixelSize: 11 }
          }
        }

        // Archivos
        Grid {
          id: rejilla
          visible: estante.items.length > 0
          columns: 3
          spacing: 8
          readonly property real lado: (cuerpo.width - spacing * 2) / 3
          Repeater {
            model: estante.items
            Item {
              id: cosa
              required property string modelData
              required property int index
              width: rejilla.lado
              height: rejilla.lado + 18
              HoverHandler { id: sobreCosa }

              // Lo que se arrastra hacia otras apps
              Item {
                id: arrastre
                width: rejilla.lado
                height: rejilla.lado
                Drag.active: arrastrar.drag.active
                Drag.dragType: Drag.Automatic
                Drag.supportedActions: Qt.CopyAction
                Drag.mimeData: { "text/uri-list": estante.urlDe(cosa.modelData) + "\r\n" }

                Rectangle { anchors.fill: parent; radius: 14; color: Qt.rgba(1, 1, 1, sobreCosa.hovered ? 0.12 : 0.06) }
                Image {
                  id: mini
                  anchors.fill: parent
                  visible: false
                  source: estante.esImagen(cosa.modelData) ? estante.urlDe(cosa.modelData) : ""
                  sourceSize: Qt.size(180, 180)
                  fillMode: Image.PreserveAspectCrop
                  asynchronous: true
                  layer.enabled: true
                }
                Rectangle { id: msk; anchors.fill: parent; radius: 14; visible: false; layer.enabled: true }
                MultiEffect { anchors.fill: parent; source: mini; maskEnabled: true; maskSource: msk; visible: mini.status === Image.Ready }
                Texto {
                  anchors.centerIn: parent
                  visible: mini.status !== Image.Ready
                  text: estante.iconoDe(cosa.modelData)
                  font.pixelSize: 30
                  color: estante.w.textoTenue
                }

                MouseArea {
                  id: arrastrar
                  anchors.fill: parent
                  drag.target: arrastre
                  cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                  onPressed: arrastre.grabToImage(function(r) { arrastre.Drag.imageSource = r.url })
                  onReleased: { arrastre.x = 0; arrastre.y = 0 }
                }
              }

              Texto {
                anchors.top: arrastre.bottom
                anchors.topMargin: 3
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                text: cosa.modelData.split("/").pop()
                font.pixelSize: 10
                color: estante.w.textoTenue
              }

              // Quitar de la bandeja (no borra el archivo)
              Rectangle {
                visible: sobreCosa.hovered
                anchors { top: parent.top; right: parent.right; margins: 4 }
                width: 20; height: 20; radius: 10
                color: Qt.rgba(0.1, 0.1, 0.1, 0.7)
                Texto { anchors.centerIn: parent; text: "\u{F0156}"; font.pixelSize: 12 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: estante.quitar(cosa.index) }
              }
            }
          }
        }

        // Franja para agregar al escritorio: fotos -> fondos, GIF -> GIFs,
        // videos -> fondo animado ligero (~/.local/bin/agregar-escritorio)
        Item {
          width: parent.width
          height: 58
          Rectangle {
            anchors.fill: parent
            radius: 16
            color: Qt.rgba(1, 1, 1, zonaAgregar.containsDrag ? 0.14 : 0.05)
            border.width: 1.5
            border.color: Qt.rgba(1, 1, 1, zonaAgregar.containsDrag ? 0.55 : 0.14)
            Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
          }
          Row {
            anchors.centerIn: parent
            spacing: 10
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0120}"; font.pixelSize: 20; color: estante.w.textoTenue }
            Column {
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2
              Texto { text: "Soltar aquí para agregar"; font.pixelSize: 12 }
              Texto { text: "fotos → fondos · GIF → GIFs · videos → animado"; font.pixelSize: 10; color: estante.w.textoTenue }
            }
          }
          DropArea {
            id: zonaAgregar
            anchors.fill: parent
            keys: ["text/uri-list"]
            onEntered: function(drag) { drag.accepted = drag.hasUrls }
            onDropped: function(drop) {
              if (!drop.hasUrls) { drop.accepted = false; return }
              var rutas = []
              for (var i = 0; i < drop.urls.length; i++) {
                var u = String(drop.urls[i])
                if (u.indexOf("file://") === 0) rutas.push(decodeURIComponent(u.slice(7)))
              }
              if (rutas.length) Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/agregar-escritorio"].concat(rutas))
              drop.acceptProposedAction()
            }
          }
        }
      }
      }
    }
  }
}
