import QtQuick
import Quickshell
import Quickshell.Wayland
import "." as K

// Muestrario del Estilo Kay: todas las piezas juntas, para revisar que algo
// nuevo encaje. Se abre con:  omarchy-shell -q kaycabel.widgets muestrario
PanelWindow {
  id: m
  signal cerrar()
  screen: Quickshell.screens[0]
  anchors { top: true; left: true }
  margins { left: 60; top: 50 }
  implicitWidth: 720
  implicitHeight: 360
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "kaycabel-menu"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

  property bool interruptor: true
  property string chip: "Anime"

  K.Vidrio {
    anchors.fill: parent
    radius: K.Estilo.radio.panel

    Column {
      x: K.Estilo.espacio.xl; y: K.Estilo.espacio.lg
      width: parent.width - K.Estilo.espacio.xl * 2
      spacing: K.Estilo.espacio.md

      Item {
        width: parent.width; height: 34
        Row {
          anchors.verticalCenter: parent.verticalCenter; spacing: K.Estilo.espacio.sm
          K.Icono { anchors.verticalCenter: parent.verticalCenter; glifo: "\u{F03D8}"; font.pixelSize: K.Estilo.icono.grande }
          K.Texto { anchors.verticalCenter: parent.verticalCenter; text: "Estilo Kay · muestrario"; font.pixelSize: K.Estilo.letra.titulo; font.bold: true }
        }
        K.Boton { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; glifo: "\u{F0156}"; onPulsado: m.cerrar() }
      }

      K.Campo { width: parent.width; ayuda: "Campo de texto: escribe y presiona Enter" }

      Row {
        spacing: 6
        Repeater {
          model: ["Todo", "Anime", "General", "Blanco y negro"]
          K.Chip { required property string modelData; nombre: modelData; activo: m.chip === modelData; onPulsado: m.chip = modelData }
        }
      }

      Row {
        width: parent.width; spacing: K.Estilo.espacio.lg
        Column {
          width: (parent.width - K.Estilo.espacio.lg) / 2; spacing: 2
          K.Opcion { glifo: "\u{F027C}"; nombre: "Opción con flecha"; flecha: true }
          K.Opcion { glifo: "\u{F0349}"; nombre: "Opción con detalle"; detalle: "Super + B" }
          K.Separador {}
          K.Interruptor { glifo: "\u{F0594}"; nombre: "Interruptor"; activo: m.interruptor; onPulsado: m.interruptor = !m.interruptor }
          K.Opcion { glifo: "\u{F0493}"; nombre: "Opción marcada"; marcada: true }
        }
        Column {
          width: (parent.width - K.Estilo.espacio.lg) / 2; spacing: K.Estilo.espacio.md
          Row {
            spacing: K.Estilo.espacio.md
            K.ImagenRedonda { width: 86; height: 86; fuente: "file://" + Quickshell.env("HOME") + "/.config/omarchy/imagenes/originales/avatar.jpg" }
            Column {
              anchors.verticalCenter: parent.verticalCenter; spacing: 4
              K.Texto { text: "Texto normal"; font.pixelSize: K.Estilo.letra.grande }
              K.Texto { text: "Texto tenue"; tono: "tenue" }
              K.Texto { text: "Texto apagado"; tono: "apagado"; font.pixelSize: K.Estilo.letra.nota }
            }
          }
          Row {
            spacing: K.Estilo.espacio.sm
            K.Boton { glifo: "\u{F04AE}" }
            K.Boton { glifo: "\u{F040A}"; lleno: true }
            K.Boton { glifo: "\u{F04AD}" }
          }
          // Barra de progreso
          Rectangle {
            width: parent.width; height: 6; radius: 3; color: K.Estilo.barraPista
            Rectangle { width: parent.width * 0.6; height: parent.height; radius: 3; color: K.Estilo.barraLlena }
          }
        }
      }
    }
  }
}
