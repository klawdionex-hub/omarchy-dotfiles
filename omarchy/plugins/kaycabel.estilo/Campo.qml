import QtQuick

// Caja de texto en forma de pastilla, con ícono de lupa y texto de ayuda.
// Ejemplo:  Campo { ayuda: "Buscar…"; onAceptado: function(t) { buscar(t) } }
Rectangle {
  id: c
  property string ayuda: ""
  property string glifo: "\u{F0349}"
  property alias texto: entrada.text
  property alias entrada: entrada
  signal aceptado(string t)
  signal cancelado()
  height: 36
  radius: height / 2
  color: entrada.activeFocus ? Estilo.rellenoFuerte : Estilo.rellenoSuave
  Behavior on color { ColorAnimation { duration: Estilo.dur(Estilo.rapida) } }
  Icono { x: 14; anchors.verticalCenter: parent.verticalCenter; glifo: c.glifo; tono: "tenue"; font.pixelSize: Estilo.icono.chico }
  TextInput {
    id: entrada
    x: 38
    width: parent.width - 52
    anchors.verticalCenter: parent.verticalCenter
    color: Estilo.texto
    font.family: Estilo.fuente
    font.pixelSize: Estilo.letra.media
    clip: true
    selectByMouse: true
    onAccepted: c.aceptado(text)
    Keys.onEscapePressed: c.cancelado()
    Texto { visible: entrada.text === ""; anchors.verticalCenter: parent.verticalCenter; text: c.ayuda; tono: "tenue" }
  }
}
