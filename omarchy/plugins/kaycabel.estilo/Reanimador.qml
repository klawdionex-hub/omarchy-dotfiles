import QtQuick

// Mantiene vivo un GIF: ponlo dentro de un AnimatedImage
//   K.Reanimador { activo: debe }
// Si el GIF se queda quieto (al prender la laptop, tras suspender o por
// cualquier otra cosa) lo vuelve a prender solo.
Item {
  id: r
  property var imagen: parent
  property bool activo: true
  visible: false
  property int ultimo: -1

  function revivir() {
    if (!imagen || !activo || imagen.frameCount <= 1) return
    imagen.paused = false
    imagen.playing = false
    imagen.playing = true
  }

  // Cada 4 s revisa que el cuadro haya avanzado
  Timer {
    interval: 4000; repeat: true
    running: r.activo && !!r.imagen && r.imagen.frameCount > 1
    onRunningChanged: r.ultimo = -1
    onTriggered: {
      var c = r.imagen.currentFrame
      if (!r.imagen.playing || r.imagen.paused || c === r.ultimo) r.revivir()
      r.ultimo = r.imagen.currentFrame
    }
  }
  onActivoChanged: if (activo) Qt.callLater(revivir)
  Connections { target: Estilo; function onReanimarChanged() { r.revivir() } }
}
