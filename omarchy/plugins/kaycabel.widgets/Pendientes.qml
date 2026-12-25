import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Lista de pendientes: escribe abajo y Enter para agregar; clic en el círculo
// para marcarlo; la × (al pasar el mouse) lo borra.
// Se guarda en ~/.local/state/kaycabel-widgets/pendientes.json
Arrastrable {
  id: pend
  nombre: "pendientes"
  width: 300
  height: Math.min(lista.contentHeight, 6 * 28) + 96

  readonly property var items: w.pendientes
  readonly property int faltan: {
    var n = 0
    for (var i = 0; i < items.length; i++) if (!items[i].hecho) n++
    return n
  }

  Tarjeta {}

  Row {
    x: 16; y: 12
    spacing: 8
    Texto { text: "\u{F0C52}"; font.pixelSize: 14; color: pend.w.textoTenue }
    Texto { text: "Pendientes"; font.pixelSize: 13; font.bold: true }
  }
  Texto {
    anchors.right: parent.right
    anchors.rightMargin: 16
    y: 12
    text: pend.items.length ? pend.faltan + " de " + pend.items.length : ""
    color: pend.w.textoTenue
    font.pixelSize: 11
  }

  ListView {
    id: lista
    x: 10; y: 38
    width: parent.width - 20
    height: Math.min(contentHeight, 6 * 28)
    clip: true
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    model: pend.items
    delegate: Item {
      id: fila
      required property var modelData
      required property int index
      width: lista.width
      height: 28
      HoverHandler { id: sobre }

      Rectangle {
        anchors.fill: parent
        radius: 8
        color: sobre.hovered ? K.Estilo.rellenoSuave : "transparent"
      }
      // Casilla
      Rectangle {
        id: casilla
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 16; height: 16; radius: 8
        color: fila.modelData.hecho ? pend.w.acento : "transparent"
        border.width: fila.modelData.hecho ? 0 : 1.5
        border.color: Qt.rgba(1, 1, 1, 0.5)
        Texto { anchors.centerIn: parent; visible: fila.modelData.hecho; text: "\u{F012C}"; color: "#111111"; font.pixelSize: 11 }
        MouseArea {
          anchors.fill: parent
          anchors.margins: -5
          cursorShape: Qt.PointingHandCursor
          onClicked: pend.w.marcarPendiente(fila.index)
        }
      }
      Texto {
        x: 32
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 62
        elide: Text.ElideRight
        text: fila.modelData.texto
        font.strikeout: fila.modelData.hecho
        color: fila.modelData.hecho ? pend.w.textoTenue : Commons.Color.foreground
      }
      Texto {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: sobre.hovered
        text: "\u{F0156}"
        color: pend.w.textoTenue
        font.pixelSize: 14
        MouseArea {
          anchors.fill: parent
          anchors.margins: -5
          cursorShape: Qt.PointingHandCursor
          onClicked: pend.w.borrarPendiente(fila.index)
        }
      }
    }
  }

  // Campo para agregar
  Rectangle {
    x: 12
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 12
    width: parent.width - 24
    height: 32
    radius: 10
    color: Qt.rgba(1, 1, 1, entrada.activeFocus ? 0.12 : 0.06)
    Texto { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0415}"; color: pend.w.textoTenue; font.pixelSize: 14 }
    TextInput {
      id: entrada
      x: 32
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - 42
      color: Commons.Color.foreground
      selectionColor: Qt.rgba(1, 1, 1, 0.3)
      font.family: Style.font.family
      font.pixelSize: 12
      maximumLength: 200
      clip: true
      selectByMouse: true
      onAccepted: {
        var t = text.trim()
        if (t.length) pend.w.agregarPendiente(t)
        text = ""
      }
      Keys.onEscapePressed: { text = ""; entrada.focus = false }
      Texto {
        visible: entrada.text.length === 0
        text: "Agregar pendiente…"
        color: K.Estilo.barraLlena
      }
    }
  }
}
