import QtQuick
import QtQuick.Effects

// Fondo teñido con los colores de una imagen (o del primer cuadro de un GIF),
// muy difuminados, con un velo oscuro encima para que el texto se lea.
//   K.FondoDifuminado { anchors.fill: parent; fuente: "file:///…/foto.gif" }
// Sin fuente (o si no carga) no se ve: queda el vidrio de siempre.
Item {
  id: fd
  property url fuente
  property real intensidad: 0.75  // cuánto color se ve
  property real velo: 0.45         // oscuridad encima (texto legible)
  property real radioArriba: 0
  property real radioAbajo: 0
  readonly property bool lista: String(fuente) !== "" && img.status === Image.Ready
  opacity: lista ? 1 : 0
  Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }

  // Imagen diminuta (5×5) estirada: manchas suaves con los colores de la
  // imagen; encima un desenfoque para quitar lo cuadriculado
  Item {
    id: lienzo
    anchors.fill: parent
    visible: false
    layer.enabled: true
    Image {
      id: img
      anchors.fill: parent
      source: fd.fuente
      sourceSize: Qt.size(5, 5)
      fillMode: Image.Stretch
      asynchronous: true
      smooth: true
    }
  }
  MultiEffect {
    anchors.fill: parent
    source: lienzo
    autoPaddingEnabled: false
    blurEnabled: true; blurMax: 48; blur: 1.0
    opacity: fd.intensidad
  }
  Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, fd.velo) }

  Rectangle {
    id: mascara
    anchors.fill: parent; visible: false; layer.enabled: true
    topLeftRadius: fd.radioArriba; topRightRadius: fd.radioArriba
    bottomLeftRadius: fd.radioAbajo; bottomRightRadius: fd.radioAbajo
  }
  layer.enabled: fd.radioArriba > 0 || fd.radioAbajo > 0
  layer.effect: MultiEffect { maskEnabled: true; maskSource: mascara }
}
