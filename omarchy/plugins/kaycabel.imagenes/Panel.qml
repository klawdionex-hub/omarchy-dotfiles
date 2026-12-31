import QtQuick
import QtQuick.Effects
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Ventanita para elegir la imagen de un lugar (monita del apagado, avatar,
// música...). Muestra ~/Pictures/GIFs en cuadrícula, animados. Clic = se pone.
// "Buscar" abre Tenor/Giphy y lo que descargues se mueve solo a GIFs
// (~/.local/bin/guardar-gifs-descargados). Esc o clic fuera para cerrar.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false

  property string lugar: ""
  property string nombreLugar: ""

  readonly property string home: Quickshell.env("HOME")
  readonly property string carpeta: home + "/Pictures/GIFs"
  readonly property real tono: 0.48
  readonly property color claro: K.Estilo.activo
  readonly property color texto: Commons.Color.popups.text
  readonly property int celda: 112

  function open(payloadJson) {
    var d = {}
    try { d = JSON.parse(payloadJson || "{}") || {} } catch (e) { d = {} }
    var l = typeof d.lugar === "string" ? d.lugar : ""
    root.lugar = /^[a-z0-9-]+$/.test(l) ? l : ""
    root.nombreLugar = typeof d.nombre === "string" ? d.nombre.slice(0, 80) : ""
    root.opened = true
  }
  function close() { root.opened = false }
  function dismiss() {
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "kaycabel.imagenes")
    else close()
  }
  function elegir(ruta) {
    if (!root.lugar) return
    Quickshell.execDetached([root.home + "/.local/bin/cambiar-imagen", root.lugar, root.nombreLugar || root.lugar, ruta])
    root.dismiss()
  }
  function otroArchivo() {
    if (!root.lugar) return
    root.dismiss()
    Quickshell.execDetached([root.home + "/.local/bin/cambiar-imagen", root.lugar, root.nombreLugar || root.lugar])
  }
  function buscar(url) {
    root.dismiss()
    Quickshell.execDetached([root.home + "/.local/bin/guardar-gifs-descargados", "10"])
    Quickshell.execDetached(["xdg-open", url])
    Quickshell.execDetached(["notify-send", "-a", "Imágenes", "-u", "low", "Buscando GIFs",
      "Los GIF que descargues en los próximos 10 minutos se guardan solos en la carpeta GIFs."])
  }

  property real s: opened ? 1 : 0
  Behavior on s {
    NumberAnimation {
      duration: Style.duration(root.opened ? 200 : 130)
      easing.type: Easing.Bezier
      easing.bezierCurve: Style.easeOut
    }
  }

  FolderListModel {
    id: archivos
    folder: "file://" + root.carpeta
    nameFilters: ["*.gif", "*.GIF", "*.png", "*.PNG", "*.jpg", "*.JPG", "*.jpeg", "*.JPEG", "*.webp", "*.WEBP"]
    showDirs: false
    sortField: FolderListModel.Time
  }

  component Boton: Rectangle {
    id: b
    property string icono: ""
    property string etiqueta: ""
    signal pulsado()
    height: 34
    width: filaB.implicitWidth + 24
    radius: 17
    color: areaB.containsMouse ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.09)
    Behavior on color { ColorAnimation { duration: Style.duration(140) } }
    Row {
      id: filaB
      anchors.centerIn: parent
      spacing: 7
      Text { textFormat: Text.PlainText; text: b.icono; color: root.claro; font.family: Style.font.family; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
      Text { textFormat: Text.PlainText; text: b.etiqueta; color: root.texto; font.family: Style.font.family; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: areaB; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
  }

  PanelWindow {
    id: ventana
    visible: root.opened || root.s > 0.001
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "kaycabel-imagenes"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; enabled: root.opened; onClicked: root.dismiss() }

    Item {
      id: teclas
      focus: true
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) { root.dismiss(); event.accepted = true; return }
        // Flechas para moverse entre las imágenes, Enter para elegir
        var n = cuadricula.count
        if (n === 0) return
        var cols = Math.max(1, Math.round(cuadricula.width / cuadricula.cellWidth))
        var i = cuadricula.currentIndex
        if (event.key === Qt.Key_Right) i = i < 0 ? 0 : Math.min(n - 1, i + 1)
        else if (event.key === Qt.Key_Left) i = i < 0 ? 0 : Math.max(0, i - 1)
        else if (event.key === Qt.Key_Down) i = i < 0 ? 0 : Math.min(n - 1, i + cols)
        else if (event.key === Qt.Key_Up) i = i < 0 ? 0 : Math.max(0, i - cols)
        else if (event.key === Qt.Key_PageDown) i = Math.min(n - 1, Math.max(0, i) + cols * 3)
        else if (event.key === Qt.Key_PageUp) i = Math.max(0, i - cols * 3)
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && i >= 0) { root.elegir(archivos.get(i, "filePath")); event.accepted = true; return }
        else return
        cuadricula.currentIndex = i
        cuadricula.positionViewAtIndex(i, GridView.Contain)
        event.accepted = true
      }
    }
    onVisibleChanged: if (visible) Qt.callLater(function() { teclas.forceActiveFocus() })

    Rectangle {
      id: tarjeta
      width: 640
      height: 520
      anchors.centerIn: parent
      radius: 24
      color: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, root.tono)
      opacity: root.s
      scale: 0.97 + 0.03 * root.s

      // Los clics dentro no cierran
      MouseArea { anchors.fill: parent; hoverEnabled: true }

      Column {
        id: cabeza
        x: 24; y: 20
        width: parent.width - 48
        spacing: 3
        Text {
          textFormat: Text.PlainText
          text: "Cambiar imagen"
          color: root.texto
          font.family: Style.font.family
          font.pixelSize: 17
          font.bold: true
        }
        Text {
          textFormat: Text.PlainText
          text: root.nombreLugar !== "" ? root.nombreLugar : "Elige una imagen"
          color: Qt.rgba(root.texto.r, root.texto.g, root.texto.b, 0.6)
          font.family: Style.font.family
          font.pixelSize: 12
          elide: Text.ElideRight
          width: parent.width
        }
      }

      GridView {
        id: cuadricula
        x: 24 + (parent.width - 48 - Math.floor((parent.width - 48) / root.celda) * root.celda) / 2
        y: cabeza.y + cabeza.height + 16
        width: Math.floor((parent.width - 48) / root.celda) * root.celda
        height: parent.height - y - 74
        cellWidth: root.celda
        cellHeight: root.celda
        clip: true
        model: archivos
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: -1

        delegate: Item {
          id: mini
          required property string filePath
          required property string fileName
          required property int index
          readonly property bool elegida: cuadricula.currentIndex === index
          width: root.celda
          height: root.celda

          Item {
            id: caja
            anchors.fill: parent
            anchors.margins: 6
            scale: areaM.containsMouse || mini.elegida ? 1.05 : 1
            Behavior on scale { NumberAnimation { duration: Style.duration(150); easing.type: K.Estilo.curva } }

            Rectangle { anchors.fill: parent; radius: 16; color: Qt.rgba(1, 1, 1, areaM.containsMouse || mini.elegida ? 0.16 : 0.07) }
            AnimatedImage {
              id: img
              anchors.fill: parent
              source: "file://" + mini.filePath
              sourceSize: Qt.size(200, 200)
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              playing: ventana.visible
              K.Reanimador { activo: ventana.visible }
              visible: false
              layer.enabled: true
            }
            Rectangle { id: msk; anchors.fill: parent; radius: 16; visible: false; layer.enabled: true }
            MultiEffect { anchors.fill: parent; source: img; maskEnabled: true; maskSource: msk; visible: img.status === Image.Ready }

            MouseArea {
              id: areaM
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.elegir(mini.filePath)
            }
          }
        }
      }

      Text {
        anchors.centerIn: cuadricula
        visible: archivos.count === 0
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        text: "Tu carpeta GIFs está vacía.\nDale a «Buscar» y lo que descargues aparecerá aquí."
        color: Qt.rgba(root.texto.r, root.texto.g, root.texto.b, 0.6)
        font.family: Style.font.family
        font.pixelSize: 13
      }

      Row {
        anchors { bottom: parent.bottom; bottomMargin: 22; horizontalCenter: parent.horizontalCenter }
        spacing: 8
        Boton { icono: "\u{F0349}"; etiqueta: "Buscar en Tenor"; onPulsado: root.buscar("https://tenor.com/es/search/anime-stickers") }
        Boton { icono: "\u{F0349}"; etiqueta: "Buscar en Giphy"; onPulsado: root.buscar("https://giphy.com/stickers") }
        Boton { icono: "\u{F0976}"; etiqueta: "Otro archivo"; onPulsado: root.otroArchivo() }
        Boton {
          icono: "\u{F024B}"; etiqueta: "Carpeta"
          onPulsado: { root.dismiss(); Quickshell.execDetached(["xdg-open", root.carpeta]) }
        }
      }
    }
  }
}
