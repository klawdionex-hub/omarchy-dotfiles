import QtQuick

// Texto del escritorio: siempre texto plano, fuente y color del estilo.
// tono: "normal" | "tenue" | "apagado"
Text {
  property string tono: "normal"
  textFormat: Text.PlainText
  color: tono === "tenue" ? Estilo.textoTenue : (tono === "apagado" ? Estilo.textoApagado : Estilo.texto)
  font.family: Estilo.fuente
  font.pixelSize: Estilo.letra.normal
}
