import QtQuick

// Mantiene vivo un GIF: ponlo dentro de un AnimatedImage (sin otros
// manejadores que toquen «playing»):   K.Reanimador { activo: debe }
// Lo prende al cargar y cuando se vuelve a ver, y si se queda quieto (al
// prender la laptop, tras suspender o por cualquier otra cosa) lo revive.
// Ojo: no cambiar «playing» dentro de onFrameCountChanged; Qt lo apaga.
Item {
  id: r
  property var imagen: parent
  property bool activo: true
  visible: false
  property int ultimo: -1
  readonly property bool listo: !!imagen && imagen.status === Image.Ready && imagen.frameCount > 1

  function revivir() {
    if (!listo) return
    if (!activo) { imagen.playing = false; return }
    imagen.paused = false
    imagen.playing = false
    imagen.playing = true
  }

  // Un momento después de cargar o de cambiar «activo»
  Timer { id: pronto; interval: 150; onTriggered: r.revivir() }
  onListoChanged: pronto.restart()
  onActivoChanged: pronto.restart()
  Component.onCompleted: if (imagen) imagen.playing = Qt.binding(function () { return r.activo && r.imagen.frameCount > 1 })

  // Cada 4 s revisa que el cuadro haya avanzado
  Timer {
    interval: 4000; repeat: true
    running: r.activo && r.listo
    onRunningChanged: r.ultimo = -1
    onTriggered: {
      var c = r.imagen.currentFrame
      if (!r.imagen.playing || r.imagen.paused || c === r.ultimo) r.revivir()
      r.ultimo = r.imagen.currentFrame
    }
  }
  Connections { target: Estilo; function onReanimarChanged() { r.revivir() } }
}
