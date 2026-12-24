import QtQuick
import qs.Commons
import qs.Commons as Commons

// Calendario del mes. Rueda del mouse = otro mes; el ícono de la derecha vuelve al actual.
Arrastrable {
  id: cal
  nombre: "calendario"
  width: 244
  height: cuerpo.implicitHeight + 28

  property int desfase: 0
  readonly property date hoy: w.ahora
  readonly property date mesVisto: new Date(hoy.getFullYear(), hoy.getMonth() + desfase, 1)
  readonly property int primerDia: w.idioma.firstDayOfWeek % 7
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
    for (var i = 0; i < 7; i++) l.push(w.idioma.dayName((primerDia + i) % 7, Locale.NarrowFormat).toUpperCase())
    return l
  }

  Tarjeta {}

  WheelHandler {
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: function(ev) {
      if (ev.angleDelta.y > 0) cal.desfase--
      else if (ev.angleDelta.y < 0) cal.desfase++
    }
  }

  Column {
    id: cuerpo
    x: 14; y: 14
    width: parent.width - 28
    spacing: 6

    Item {
      width: parent.width
      height: 22
      Texto {
        anchors.verticalCenter: parent.verticalCenter
        x: 4
        text: cal.w.mayuscula(cal.mesVisto.toLocaleDateString(cal.w.idioma, "MMMM yyyy"))
        font.pixelSize: 14
        font.bold: true
      }
      Texto {
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 4
        visible: cal.desfase !== 0
        text: "\u{F00F6}"
        color: cal.w.textoTenue
        font.pixelSize: 15
        MouseArea {
          anchors.fill: parent
          anchors.margins: -6
          cursorShape: Qt.PointingHandCursor
          onClicked: cal.desfase = 0
        }
      }
    }

    Grid {
      columns: 7
      width: parent.width
      Repeater {
        model: cal.nombresDias
        Texto {
          required property string modelData
          width: cuerpo.width / 7
          height: 18
          horizontalAlignment: Text.AlignHCenter
          text: modelData
          color: cal.w.textoTenue
          font.pixelSize: 10
          font.bold: true
        }
      }
      Repeater {
        model: cal.celdas
        Item {
          required property var modelData
          width: cuerpo.width / 7
          height: 26
          Rectangle {
            anchors.centerIn: parent
            width: 22; height: 22; radius: 11
            color: cal.w.acento
            visible: modelData.hoy
          }
          Texto {
            anchors.centerIn: parent
            text: modelData.dia
            font.bold: modelData.hoy
            color: modelData.hoy ? "#111111" : (modelData.mes ? Commons.Color.foreground : Qt.rgba(1, 1, 1, 0.25))
          }
        }
      }
    }
  }
}
