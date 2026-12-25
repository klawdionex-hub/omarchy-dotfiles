import QtQuick

// Ícono Material Design de la fuente Nerd (los mismos que usa end4-pC/Caelestia).
// Ejemplo:  Icono { glifo: "\u{F0349}" }   (buscar: https://pictogrammers.com/library/mdi/)
Texto {
  property string glifo: ""
  text: glifo
  font.pixelSize: Estilo.icono.normal
}
