import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Widgets sobre el fondo de pantalla (fase 1: reloj y calendario).
// Viven en la capa "bottom": encima del fondo y debajo de las ventanas, así que
// se tapan solos cuando hay ventanas. Se arrastran con el mouse y su posición
// se guarda en ~/.local/state/kaycabel-widgets/posiciones.json.
// Ahorro de energía: no hay animaciones continuas; el reloj se redibuja una vez
// por minuto (justo al cambiar el minuto) y el calendario una vez al día.
// Ideas tomadas de end4-pC (pctrade, GPL-3.0), basado en illogical-impulse (end-4).
Item {
  id: root

  property var shell: null

  // ---- Estilo (igual que el tablero) ----
  readonly property color texto: Commons.Color.foreground
  readonly property color textoTenue: Qt.rgba(texto.r, texto.g, texto.b, 0.6)
  readonly property color acento: Qt.rgba(0.88, 0.88, 0.88, 1)
  readonly property color sombra: Qt.rgba(0, 0, 0, 0.35)
  readonly property real tono: 0.48
  readonly property color fondoTarjeta: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g, Commons.Color.popups.background.b, tono)
  readonly property string fuente: Style.font.family
  readonly property var idioma: Qt.locale(Commons.I18n.formatLocale)

  // ---- Hora: un solo temporizador que despierta al cambiar el minuto ----
  property date ahora: new Date()
  function msHastaSiguienteMinuto() { return 60000 - (Date.now() % 60000) + 40 }
  Timer {
    id: tic
    interval: root.msHastaSiguienteMinuto()
    running: true
    onTriggered: {
      root.ahora = new Date()
      interval = root.msHastaSiguienteMinuto()
      restart()
    }
  }

  // ---- Posiciones guardadas ----
  readonly property var porDefecto: ({
    reloj: { x: 70, y: 60 },
    calendario: { x: 74, y: 210 }
  })
  property var posiciones: porDefecto
  property bool cargado: false

  FileView {
    id: archivo
    path: Quickshell.env("HOME") + "/.local/state/kaycabel-widgets/posiciones.json"
    printErrors: false
    onLoaded: {
      try {
        var datos = JSON.parse(archivo.text())
        var res = {}
        for (var k in root.porDefecto) {
          var p = datos[k]
          res[k] = (p && isFinite(p.x) && isFinite(p.y)) ? { x: Number(p.x), y: Number(p.y) } : root.porDefecto[k]
        }
        root.posiciones = res
      } catch (e) {
        console.log("[kaycabel.widgets] posiciones ilegibles, uso las de fábrica")
      }
      root.cargado = true
    }
    onLoadFailed: root.cargado = true
  }

  function guardar(nombre, x, y) {
    var res = {}
    for (var k in root.posiciones) res[k] = root.posiciones[k]
    res[nombre] = { x: Math.round(x), y: Math.round(y) }
    root.posiciones = res
    archivo.setText(JSON.stringify(res, null, 2) + "\n")
  }

  // Solo la primera letra en mayúscula ("Miércoles, 23 de diciembre")
  function mayuscula(t) { return t.length ? t.charAt(0).toUpperCase() + t.slice(1) : t }

  // ---- Piezas comunes ----
  component Texto: Text {
    textFormat: Text.PlainText
    color: root.texto
    font.family: root.fuente
  }

  // Texto con una sombra suave (una copia desplazada: mucho más barato que un efecto)
  component TextoSombra: Item {
    property alias text: frente.text
    property alias font: frente.font
    property alias color: frente.color
    implicitWidth: frente.implicitWidth
    implicitHeight: frente.implicitHeight
    Text {
      x: 1; y: 2
      textFormat: Text.PlainText
      text: frente.text
      font: frente.font
      color: root.sombra
    }
    Text {
      id: frente
      textFormat: Text.PlainText
      color: root.texto
      font.family: root.fuente
    }
  }

  // Contenedor arrastrable que recuerda su posición
  component Arrastrable: Item {
    id: arr
    required property string nombre
    property Item area: null
    readonly property var pos: root.posiciones[nombre] || root.porDefecto[nombre]
    x: Math.max(0, Math.min(pos.x, (parent ? parent.width : 9999) - width))
    y: Math.max(0, Math.min(pos.y, (parent ? parent.height : 9999) - height))
    scale: raton.pressed ? 1.03 : 1
    Behavior on scale { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }

    MouseArea {
      id: raton
      anchors.fill: parent
      z: -1
      cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
      drag.target: arr
      drag.minimumX: 0
      drag.minimumY: 0
      drag.maximumX: arr.parent ? arr.parent.width - arr.width : 0
      drag.maximumY: arr.parent ? arr.parent.height - arr.height : 0
      drag.threshold: 4
      onReleased: {
        if (drag.active || arr.x !== arr.pos.x || arr.y !== arr.pos.y) {
          var nx = arr.x, ny = arr.y
          root.guardar(arr.nombre, nx, ny)
          arr.x = Qt.binding(function() { return Math.max(0, Math.min(arr.pos.x, (arr.parent ? arr.parent.width : 9999) - arr.width)) })
          arr.y = Qt.binding(function() { return Math.max(0, Math.min(arr.pos.y, (arr.parent ? arr.parent.height : 9999) - arr.height)) })
        }
      }
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData
      visible: root.cargado
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-widgets"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      // Solo los widgets reciben el mouse; el resto del escritorio queda libre
      mask: Region {
        regions: [
          Region { item: reloj },
          Region { item: calendario }
        ]
      }

      Item {
        id: lienzo
        anchors.fill: parent

        // ================= Reloj =================
        Arrastrable {
          id: reloj
          nombre: "reloj"
          width: columnaReloj.implicitWidth
          height: columnaReloj.implicitHeight

          Column {
            id: columnaReloj
            spacing: -4
            TextoSombra {
              text: Qt.formatTime(root.ahora, "HH:mm")
              font.family: root.fuente
              font.pixelSize: 76
              font.weight: Font.Light
            }
            TextoSombra {
              x: 4
              text: root.mayuscula(root.ahora.toLocaleDateString(root.idioma, "dddd, d 'de' MMMM"))
              font.family: root.fuente
              font.pixelSize: 17
              color: Qt.rgba(root.texto.r, root.texto.g, root.texto.b, 0.85)
            }
          }
        }

        // ================= Calendario =================
        Arrastrable {
          id: calendario
          nombre: "calendario"
          width: 244
          height: cuerpoCal.implicitHeight + 28

          property int desfase: 0   // meses hacia adelante/atrás (rueda del mouse)
          readonly property date hoy: root.ahora
          readonly property date mesVisto: new Date(hoy.getFullYear(), hoy.getMonth() + desfase, 1)
          readonly property int primerDia: root.idioma.firstDayOfWeek % 7   // 1 = lunes
          readonly property var celdas: {
            var a = mesVisto.getFullYear(), m = mesVisto.getMonth()
            var inicio = (new Date(a, m, 1).getDay() - primerDia + 7) % 7
            var dias = new Date(a, m + 1, 0).getDate()
            var previos = new Date(a, m, 0).getDate()
            var lista = []
            for (var i = 0; i < inicio; i++) lista.push({ dia: previos - inicio + i + 1, mes: false, hoy: false })
            for (var d = 1; d <= dias; d++)
              lista.push({ dia: d, mes: true, hoy: d === hoy.getDate() && m === hoy.getMonth() && a === hoy.getFullYear() })
            var sig = 1
            while (lista.length % 7 !== 0 || lista.length < 35) lista.push({ dia: sig++, mes: false, hoy: false })
            return lista
          }
          readonly property var nombresDias: {
            var l = []
            for (var i = 0; i < 7; i++) l.push(root.idioma.dayName((primerDia + i) % 7, Locale.NarrowFormat).toUpperCase())
            return l
          }

          Rectangle {
            anchors.fill: parent
            radius: 20
            color: root.fondoTarjeta
          }

          WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(ev) {
              if (ev.angleDelta.y > 0) calendario.desfase--
              else if (ev.angleDelta.y < 0) calendario.desfase++
            }
          }

          Column {
            id: cuerpoCal
            x: 14; y: 14
            width: parent.width - 28
            spacing: 6

            Item {
              width: parent.width
              height: 22
              Texto {
                anchors.verticalCenter: parent.verticalCenter
                x: 4
                text: root.mayuscula(calendario.mesVisto.toLocaleDateString(root.idioma, "MMMM yyyy"))
                font.pixelSize: 14
                font.bold: true
              }
              // Volver al mes actual
              Texto {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 4
                visible: calendario.desfase !== 0
                text: "\u{F00F6}"
                color: root.textoTenue
                font.pixelSize: 15
                MouseArea {
                  anchors.fill: parent
                  anchors.margins: -6
                  cursorShape: Qt.PointingHandCursor
                  onClicked: calendario.desfase = 0
                }
              }
            }

            Grid {
              columns: 7
              width: parent.width
              Repeater {
                model: calendario.nombresDias
                Texto {
                  required property string modelData
                  width: cuerpoCal.width / 7
                  height: 18
                  horizontalAlignment: Text.AlignHCenter
                  text: modelData
                  color: root.textoTenue
                  font.pixelSize: 10
                  font.bold: true
                }
              }
              Repeater {
                model: calendario.celdas
                Item {
                  required property var modelData
                  width: cuerpoCal.width / 7
                  height: 26
                  Rectangle {
                    anchors.centerIn: parent
                    width: 22; height: 22; radius: 11
                    color: root.acento
                    visible: modelData.hoy
                  }
                  Texto {
                    anchors.centerIn: parent
                    text: modelData.dia
                    font.pixelSize: 12
                    font.bold: modelData.hoy
                    color: modelData.hoy ? "#111111" : (modelData.mes ? root.texto : Qt.rgba(1, 1, 1, 0.25))
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
