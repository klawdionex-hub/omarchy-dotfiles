import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Bandeja de notificaciones (2026-12-25): sale a la derecha de la barra lateral
// izquierda, pegada a ella con curvas cóncavas y el mismo vidrio, desde la
// campanita de la burbuja. Agrupadas por app, la más nueva arriba. Clic abre (y
// la quita), la × la quita, la escoba limpia todo; no molestar arriba a la derecha.
// Los datos vienen de Avisos.qml (historial de Omarchy, solo lectura).
// Se cierra al sacar el mouse de la barra y de la bandeja, o con Esc.
Item {
  id: bandeja
  required property var lateral
  required property var bar
  readonly property var av: bar.avisos
  readonly property int ancho: 380
  readonly property int radio: 20
  readonly property color textoTenue: K.Estilo.textoTenue
  property var abiertos: ({})          // grupos expandidos

  // Lo que hay (y lo que llegue mientras) cuenta como visto mientras está abierta
  readonly property bool mirando: lateral.bandejaAbierta
  onMirandoChanged: if (mirando) av.marcarVistas()
  Connections {
    target: bandeja.av
    function onTodasChanged() { if (bandeja.mirando) bandeja.av.marcarVistas() }
  }

  // Cierre al salir el mouse de la barra y de la bandeja
  property bool encimaPanel: false
  readonly property bool cerca: lateral.encimaBarra || encimaPanel
  onCercaChanged: { if (cerca) cerrar.stop(); else if (lateral.bandejaAbierta) cerrar.restart() }
  Timer { id: cerrar; interval: 450; onTriggered: if (!bandeja.cerca) bandeja.lateral.bandejaAbierta = false }

  component Texto: Text {
    textFormat: Text.PlainText
    color: K.Estilo.texto
    font.family: Style.font.family
    font.pixelSize: 13
    elide: Text.ElideRight
  }
  component Tarjeta: Rectangle {
    radius: 14
    color: K.Estilo.rellenoSuave
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData
      readonly property bool aqui: bandeja.lateral.bandejaPantalla === "" || bandeja.lateral.bandejaPantalla === modelData.name
      readonly property bool activa: aqui && bandeja.lateral.bandejaAbierta
      visible: activa || forma.s > 0.001
      // Igual que la barra lateral: empieza debajo de la barra de arriba
      anchors { top: true; bottom: true; left: true }
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 0
      implicitWidth: bandeja.lateral.grosor + bandeja.ancho + 4
      color: "transparent"
      WlrLayershell.namespace: "kaycabel-avisos"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: activa ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
      mask: Region { item: ventana.activa ? zona : null }

      Item {
        id: forma
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: bandeja.lateral.bandejaAbierta = false

        property real s: ventana.activa ? 1 : 0
        // Se extiende desde la barra al abrir y se recoge dentro de ella al cerrar (estilo Caelestia)
        Behavior on s {
          NumberAnimation {
            duration: Style.duration(ventana.activa ? 360 : 300)
            easing.type: ventana.activa ? Easing.OutCubic : Easing.InOutCubic
          }
        }

        readonly property real xb: bandeja.lateral.grosor
        readonly property real r: Math.min(14, bandeja.ancho * s)
        readonly property real py: 14
        readonly property real ph: Math.min(height - py - 14, Math.max(150, 64 + lista.contentHeight + 14))
        readonly property real x1: xb + Math.max(0.5, bandeja.ancho * s)
        readonly property real rr: Math.max(0.01, Math.min(bandeja.radio, (x1 - xb) / 2))

        // Solo el panel recibe el mouse
        Item {
          id: zona
          x: forma.xb; y: forma.py
          width: bandeja.ancho; height: forma.ph
        }
        // Mouse encima de la bandeja: el detector va en la capa de afuera para que
        // las tarjetas de encima no lo tapen (la máscara ya limita a la bandeja)
        HoverHandler { onHoveredChanged: bandeja.encimaPanel = hovered }

        Shape {
          anchors.fill: parent
          visible: forma.s > 0.001
          preferredRendererType: Shape.CurveRenderer
          ShapePath {
            fillColor: bandeja.lateral.colorVidrio
            strokeColor: "transparent"
            strokeWidth: 0
            startX: forma.xb
            startY: forma.py - forma.r
            PathArc { x: forma.xb + forma.r; y: forma.py; radiusX: Math.max(0.01, forma.r); radiusY: Math.max(0.01, forma.r); direction: PathArc.Counterclockwise }
            PathLine { x: forma.x1 - forma.rr; y: forma.py }
            PathArc { x: forma.x1; y: forma.py + forma.rr; radiusX: forma.rr; radiusY: forma.rr }
            PathLine { x: forma.x1; y: forma.py + forma.ph - forma.rr }
            PathArc { x: forma.x1 - forma.rr; y: forma.py + forma.ph; radiusX: forma.rr; radiusY: forma.rr }
            PathLine { x: forma.xb + forma.r; y: forma.py + forma.ph }
            PathArc { x: forma.xb; y: forma.py + forma.ph + forma.r; radiusX: Math.max(0.01, forma.r); radiusY: Math.max(0.01, forma.r); direction: PathArc.Counterclockwise }
            PathLine { x: forma.xb; y: forma.py - forma.r }
          }
        }

        Item {
          id: interior
          x: forma.xb + 16; y: forma.py + 12
          width: bandeja.ancho - 32
          height: forma.ph - 24
          // El contenido sale cuando el vidrio ya casi llegó, y se va primero al cerrar
          opacity: Math.max(0, (forma.s - 0.6) / 0.4)

          // Encabezado
          Item {
            id: cabeza
            width: parent.width; height: 30
            Column {
              anchors.verticalCenter: parent.verticalCenter
              Texto { text: "Notificaciones"; font.pixelSize: 15; font.bold: true }
              Texto {
                text: bandeja.av.silencio ? "No molestar · todo llega aquí"
                      : (bandeja.av.todas.length === 0 ? "Todo tranquilo"
                      : (bandeja.av.todas.length === 1 ? "1 en la bandeja" : bandeja.av.todas.length + " en la bandeja"))
                color: bandeja.textoTenue; font.pixelSize: 11
              }
            }
            Row {
              anchors { right: parent.right; verticalCenter: parent.verticalCenter }
              spacing: 6
              K.Boton {
                tam: 30; tamIcono: 15
                glifo: bandeja.av.silencio ? "\u{F009B}" : "\u{F009A}"
                ayuda: "No molestar"
                lleno: bandeja.av.silencio
                onPulsado: bandeja.av.alternarSilencio()
              }
              K.Boton {
                tam: 30; tamIcono: 15
                glifo: "\u{F00E2}"
                ayuda: "Limpiar todo"
                opacity: bandeja.av.todas.length > 0 ? 1 : 0.35
                enabled: bandeja.av.todas.length > 0
                onPulsado: bandeja.av.limpiarTodo()
              }
            }
          }

          // Vacía
          Column {
            visible: bandeja.av.todas.length === 0
            anchors { horizontalCenter: parent.horizontalCenter; top: cabeza.bottom; topMargin: 28 }
            spacing: 6
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{F009A}"; font.pixelSize: 28; color: K.Estilo.textoApagado }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: "Sin notificaciones"; color: bandeja.textoTenue; font.pixelSize: 12 }
          }

          ListView {
            id: lista
            readonly property var av: bandeja.av
            anchors { left: parent.left; right: parent.right; top: cabeza.bottom; topMargin: 10; bottom: parent.bottom }
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: bandeja.av.grupos
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
            displaced: Transition { NumberAnimation { property: "y"; duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
            delegate: Tarjeta {
              id: grupo
              required property var modelData
              readonly property bool expandido: !!bandeja.abiertos[modelData.clave]
              readonly property var visibles: expandido ? modelData.lista : modelData.lista.slice(0, 2)
              width: ListView.view.width
              height: colGrupo.implicitHeight + 16
              HoverHandler { id: sobreGrupo }
              Column {
                id: colGrupo
                x: 12; y: 8
                width: parent.width - 24
                spacing: 4
                // Encabezado: icono, app, cuántas, × para quitar el grupo
                Item {
                  width: parent.width; height: 22
                  IconImage {
                    id: iconoApp
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 16
                    readonly property string nombreIcono: {
                      if (grupo.modelData.icono) return grupo.modelData.icono
                      var d = DesktopEntries.heuristicLookup(grupo.modelData.app)
                      return d && d.icon ? d.icon : ""
                    }
                    source: nombreIcono === "" ? "" : (nombreIcono.indexOf("/") === 0 ? "file://" + nombreIcono
                            : (nombreIcono.indexOf("file:") === 0 ? nombreIcono : Quickshell.iconPath(nombreIcono, true)))
                    visible: status === Image.Ready
                  }
                  Texto {
                    visible: !iconoApp.visible
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u{F009A}"; font.pixelSize: 14; color: bandeja.textoTenue
                  }
                  Texto {
                    anchors { left: parent.left; leftMargin: 24; right: accionesGrupo.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: grupo.modelData.app + (grupo.modelData.lista.length > 1 ? "  ·  " + grupo.modelData.lista.length : "")
                    font.pixelSize: 12; font.bold: true
                  }
                  Row {
                    id: accionesGrupo
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Texto {
                      anchors.verticalCenter: parent.verticalCenter
                      text: bandeja.av.hace(grupo.modelData.lista[0].ts)
                      color: K.Estilo.textoApagado; font.pixelSize: 11
                    }
                    K.Boton {
                      tam: 22; tamIcono: 13
                      glifo: grupo.expandido ? "\u{F0143}" : "\u{F0140}"
                      visible: grupo.modelData.lista.length > 2
                      onPulsado: { var a = Object.assign({}, bandeja.abiertos); a[grupo.modelData.clave] = !grupo.expandido; bandeja.abiertos = a }
                    }
                    K.Boton {
                      tam: 22; tamIcono: 13
                      glifo: "\u{F0156}"
                      opacity: sobreGrupo.hovered ? 1 : 0
                      Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
                      onPulsado: bandeja.av.quitarGrupo(grupo.modelData)
                    }
                  }
                }
                // Las notificaciones del grupo
                Repeater {
                  model: grupo.visibles
                  Item {
                    id: fila
                    required property var modelData
                    width: colGrupo.width
                    height: textosFila.implicitHeight + 8
                    HoverHandler { id: sobreFila }
                    Rectangle {
                      anchors.fill: parent; radius: 8
                      color: sobreFila.hovered ? K.Estilo.rellenoSuave : "transparent"
                      Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
                    }
                    MouseArea {
                      id: areaFila
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: {
                        bandeja.av.abrir(fila.modelData)
                        bandeja.av.quitar(fila.modelData.key)
                        bandeja.lateral.bandejaAbierta = false
                      }
                    }
                    Column {
                      id: textosFila
                      x: 8; y: 4
                      width: parent.width - 16 - (grupo.modelData.lista.length > 1 ? 56 : 24)
                      spacing: 1
                      Texto { width: parent.width; text: fila.modelData.summary || ""; font.pixelSize: 12; visible: text !== "" }
                      Texto {
                        width: parent.width
                        text: String(fila.modelData.body || "").replace(/^\s*<a [^>]*>[^<]*<\/a>\s*/i, "").replace(/<[^>]+>/g, "").replace(/^\s*[a-z0-9.-]+\.(com|net|org|app|gg)(:\d+)?\s*/i, "").replace(/\s+/g, " ")
                        visible: text !== ""
                        color: bandeja.textoTenue; font.pixelSize: 11
                        wrapMode: Text.WordWrap; maximumLineCount: 2
                      }
                    }
                    Texto {
                      visible: grupo.modelData.lista.length > 1 && !sobreFila.hovered
                      anchors { right: parent.right; rightMargin: 8; top: parent.top; topMargin: 5 }
                      text: bandeja.av.hace(fila.modelData.ts)
                      color: K.Estilo.textoApagado; font.pixelSize: 10
                    }
                    K.Boton {
                      anchors { right: parent.right; rightMargin: 2; top: parent.top; topMargin: 1 }
                      tam: 20; tamIcono: 12
                      glifo: "\u{F0156}"
                      visible: sobreFila.hovered
                      onPulsado: bandeja.av.quitar(fila.modelData.key)
                    }
                  }
                }
                Texto {
                  visible: !grupo.expandido && grupo.modelData.lista.length > 2
                  text: "y " + (grupo.modelData.lista.length - 2) + " más"
                  color: K.Estilo.textoApagado; font.pixelSize: 11
                  leftPadding: 8
                }
              }
            }
          }
        }
      }
    }
  }
}
