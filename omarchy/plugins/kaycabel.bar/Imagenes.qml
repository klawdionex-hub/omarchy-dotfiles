import QtQuick
import Quickshell
import Quickshell.Io

// Imágenes cambiables (monita, avatar...). Lee ~/.config/omarchy/imagenes/imagenes.json,
// que escribe ~/.local/bin/cambiar-imagen; cambia al momento al guardarse.
// Copia idéntica en kaycabel.sesion, kaycabel.bar y kaycabel.widgets.
Item {
  id: im
  visible: false
  property var mapa: ({})
  readonly property string home: Quickshell.env("HOME")

  function ruta(lugar, defecto) {
    var p = im.mapa[lugar]
    return (typeof p === "string" && p.charAt(0) === "/") ? "file://" + p : defecto
  }
  // Abre la ventanita de GIFs (plugin kaycabel.imagenes) para ese lugar.
  function cambiar(lugar, nombre) {
    Quickshell.execDetached(["/usr/share/omarchy/bin/omarchy-shell", "shell", "summon", "kaycabel.imagenes",
      JSON.stringify({ lugar: lugar, nombre: nombre })])
  }

  FileView {
    id: archivo
    path: im.home + "/.config/omarchy/imagenes/imagenes.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try { var m = JSON.parse(archivo.text()); im.mapa = (m && typeof m === "object") ? m : {} }
      catch (e) { }
    }
  }
}
