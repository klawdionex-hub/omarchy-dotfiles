import QtQuick
import QtQuick.Effects

// Imagen (o GIF animado) recortada con esquinas redondas. Mientras carga
// muestra un recuadro suave; si falla, un ícono.
// Ejemplo:  ImagenRedonda { width: 86; height: 86; fuente: "file:///..." }
Item {
  id: ir
  property url fuente: ""
  property int radio: Estilo.radio.medio
  property bool animada: /\.gif$/i.test(String(fuente))
  property size tamFuente: Qt.size(width * 2, height * 2)
  property string glifoFalla: "\u{F02E9}"
  readonly property bool lista: (animada ? anim.status : fija.status) === Image.Ready

  Rectangle { anchors.fill: parent; radius: ir.radio; color: Estilo.rellenoSuave }
  Image {
    id: fija
    anchors.fill: parent
    visible: false
    source: ir.animada ? "" : ir.fuente
    sourceSize: ir.tamFuente
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    layer.enabled: true
  }
  AnimatedImage {
    id: anim
    anchors.fill: parent
    visible: false
    source: ir.animada ? ir.fuente : ""
    fillMode: Image.PreserveAspectCrop
    playing: ir.visible
    Reanimador { activo: ir.visible }
    layer.enabled: true
  }
  Rectangle { id: mascara; anchors.fill: parent; radius: ir.radio; visible: false; layer.enabled: true }
  MultiEffect { anchors.fill: parent; source: ir.animada ? anim : fija; maskEnabled: true; maskSource: mascara; visible: ir.lista }
  Icono { anchors.centerIn: parent; visible: !ir.lista && String(ir.fuente) !== ""; glifo: ir.glifoFalla; tono: "apagado"; font.pixelSize: Estilo.icono.enorme }
}
