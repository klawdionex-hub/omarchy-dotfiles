import QtQuick
import qs.Commons
import qs.Commons as Commons

// Texto simple, siempre como texto plano (nunca interpreta etiquetas)
Text {
  textFormat: Text.PlainText
  color: Commons.Color.foreground
  font.family: Style.font.family
  font.pixelSize: 12
}
