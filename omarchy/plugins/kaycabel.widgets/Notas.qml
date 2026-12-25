import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Notas rápidas. Clic para escribir; se guardan solas (1 s después de dejar de
// escribir) en ~/.local/state/kaycabel-widgets/notas.txt
Arrastrable {
  id: notas
  nombre: "notas"
  width: 300
  height: 150

  Tarjeta {}

  Row {
    x: 16; y: 12
    spacing: 8
    Texto { text: "\u{F0219}"; font.pixelSize: 14; color: notas.w.textoTenue }
    Texto { text: "Notas"; font.pixelSize: 13; font.bold: true }
  }

  Flickable {
    id: desliza
    x: 16; y: 38
    width: parent.width - 32
    height: parent.height - 50
    clip: true
    contentHeight: editor.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height

    TextEdit {
      id: editor
      width: desliza.width
      textFormat: TextEdit.PlainText
      wrapMode: TextEdit.Wrap
      color: Commons.Color.foreground
      selectionColor: Qt.rgba(1, 1, 1, 0.3)
      selectedTextColor: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: 12
      selectByMouse: true
      text: notas.w.textoNotas
      onTextChanged: if (activeFocus) guardar.restart()
      onCursorRectangleChanged: {
        var r = cursorRectangle
        if (r.y < desliza.contentY) desliza.contentY = r.y
        else if (r.y + r.height > desliza.contentY + desliza.height) desliza.contentY = r.y + r.height - desliza.height
      }
      Keys.onEscapePressed: editor.focus = false

      Texto {
        visible: editor.text.length === 0 && !editor.activeFocus
        text: "Escribe aquí…"
        color: K.Estilo.barraLlena
      }
    }
  }

  Timer { id: guardar; interval: 1000; onTriggered: notas.w.guardarNotas(editor.text) }
}
