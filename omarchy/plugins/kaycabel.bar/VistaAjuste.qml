import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Vista previa de ajustes (2026-12-25): 1 s con el cursor sobre Wi-Fi,
// Bluetooth, volumen o batería en la burbuja de abajo de la barra lateral, y
// se infla una burbuja con el estado y controles rápidos (prender/apagar,
// volumen, modo de energía). El clic sigue abriendo el panel completo de
// Omarchy. Lee los datos que Quickshell ya tiene; no consulta nada por su cuenta.
Item {
  id: vista
  required property var lateral
  required property var bar

  readonly property string clave: lateral.vistaAjuste
  readonly property bool activa: clave !== ""
  property string ultima: ""
  onClaveChanged: if (clave !== "") ultima = clave
  readonly property int ancho: 280

  // ---- Wi-Fi ----
  readonly property var dispositivos: Networking.devices ? Networking.devices.values : []
  function dispositivo(tipo) {
    var resp = null
    for (var i = 0; i < dispositivos.length; i++) {
      var d = dispositivos[i]
      if (!d || d.type !== tipo) continue
      if (d.connected) return d
      if (!resp) resp = d
    }
    return resp
  }
  readonly property var wifi: dispositivo(DeviceType.Wifi)
  readonly property var cable: dispositivo(DeviceType.Wired)
  readonly property var redes: wifi && wifi.networks ? wifi.networks.values : []
  readonly property var redActual: {
    for (var i = 0; i < redes.length; i++) if (redes[i] && redes[i].connected) return redes[i]
    return null
  }
  readonly property int senal: redActual ? Math.round((redActual.signalStrength || 0) * 100) : 0
  function iconoWifi(s) {
    if (!Networking.wifiEnabled) return "\u{F092D}"
    if (!redActual) return "\u{F092F}"
    return s > 75 ? "\u{F0928}" : (s > 50 ? "\u{F0925}" : (s > 25 ? "\u{F0922}" : "\u{F091F}"))
  }

  // ---- Bluetooth ----
  readonly property var adaptador: Bluetooth.defaultAdapter
  readonly property var conectados: {
    var ds = Bluetooth.devices ? Bluetooth.devices.values : []
    return ds.filter(function(d) { return d && d.connected })
  }

  // ---- Volumen ----
  readonly property var salida: Pipewire.defaultAudioSink
  PwObjectTracker { objects: vista.activa && vista.salida ? [vista.salida] : [] }
  readonly property real volumen: salida && salida.audio ? salida.audio.volume : 0
  readonly property bool silenciado: salida && salida.audio ? salida.audio.muted : false

  // ---- Batería ----
  readonly property var bateria: UPower.displayDevice
  readonly property int porcentaje: bateria ? Math.round(bateria.percentage * 100) : 0
  readonly property bool cargando: bateria && (bateria.state === UPowerDeviceState.Charging || bateria.state === UPowerDeviceState.FullyCharged || !UPower.onBattery)
  function horas(seg) {
    seg = Math.max(0, Math.round(Number(seg) || 0))
    var h = Math.floor(seg / 3600), m = Math.round((seg % 3600) / 60)
    return h > 0 ? h + " h " + m + " min" : m + " min"
  }

  // ---- Encabezado según el ajuste ----
  readonly property var info: {
    var k = ultima
    if (k === "omarchy.network") {
      if (cable && cable.connected && !redActual) return { glifo: "\u{F0200}", titulo: "Internet", sub: "Conectado por cable" }
      return { glifo: iconoWifi(senal), titulo: "Wi-Fi",
               sub: !Networking.wifiEnabled ? "Apagado" : (redActual ? "Conectado a " + (redActual.name || "una red") : "Sin conexión") }
    }
    if (k === "omarchy.bluetooth") {
      var on = adaptador && adaptador.enabled
      return { glifo: on ? (conectados.length > 0 ? "\u{F00B1}" : "\u{F00AF}") : "\u{F00B2}", titulo: "Bluetooth",
               sub: !adaptador ? "No disponible" : (!on ? "Apagado" : (conectados.length === 0 ? "Encendido, nada conectado"
                    : (conectados.length === 1 ? "1 dispositivo conectado" : conectados.length + " dispositivos conectados"))) }
    }
    if (k === "omarchy.audio") {
      var v = Math.round(volumen * 100)
      return { glifo: silenciado || v === 0 ? "\u{F075F}" : (v < 35 ? "\u{F057F}" : (v < 70 ? "\u{F0580}" : "\u{F057E}")),
               titulo: "Volumen", sub: silenciado ? "Silenciado" : v + " %" }
    }
    if (k === "omarchy.power") {
      var e = bateria && bateria.state === UPowerDeviceState.FullyCharged ? "Llena"
            : (cargando ? (bateria && bateria.timeToFull > 0 ? "Cargando · llena en " + horas(bateria.timeToFull) : "Conectada")
            : (bateria && bateria.timeToEmpty > 0 ? "Quedan " + horas(bateria.timeToEmpty) : "Con batería"))
      var p = porcentaje
      return { glifo: cargando ? "\u{F0084}" : (p > 90 ? "\u{F0079}" : (p > 60 ? "\u{F0080}" : (p > 30 ? "\u{F007D}" : "\u{F007A}"))),
               titulo: "Batería · " + p + " %", sub: e }
    }
    return { glifo: "", titulo: "", sub: "" }
  }

  // Abrir / cerrar: se infla con rebote y se desinfla al irse
  property real inflado: 0
  property real visibilidad: 0
  // Estilo Caelestia: al abrir, el vidrio se extiende desde la barra y el contenido
  // aparece mientras se estira; al cerrar, el contenido se apaga primero y el vidrio
  // se recoge de regreso dentro de la barra (sin desvanecerse de golpe).
  onActivaChanged: {
    if (activa) { recoger.stop(); apagar.stop(); extender.restart(); encender.restart() }
    else { extender.stop(); encender.stop(); apagar.restart(); recoger.restart() }
  }
  NumberAnimation { id: extender; target: vista; property: "inflado"; to: 1; duration: Style.duration(480); easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1.0, 1.0, 1.0] }
  SequentialAnimation {
    id: encender
    PauseAnimation { duration: Style.duration(170) }
    NumberAnimation { target: vista; property: "visibilidad"; to: 1; duration: Style.duration(280); easing.type: Easing.OutCubic }
  }
  NumberAnimation { id: apagar; target: vista; property: "visibilidad"; to: 0; duration: Style.duration(160); easing.type: Easing.OutQuad }
  SequentialAnimation {
    id: recoger
    PauseAnimation { duration: Style.duration(80) }
    NumberAnimation { target: vista; property: "inflado"; to: 0; duration: Style.duration(400); easing.type: Easing.Bezier; easing.bezierCurve: [0.4, 0.0, 0.2, 1.0, 1.0, 1.0] }
  }

  component Texto: Text {
    textFormat: Text.PlainText
    color: K.Estilo.texto
    font.family: Style.font.family
    font.pixelSize: 13
    elide: Text.ElideRight
  }
  // Fila con interruptor
  component FilaInterruptor: Item {
    id: fi
    property string nombre: ""
    property bool activo: false
    signal pulsado()
    width: parent ? parent.width : 200; height: 34
    Rectangle { anchors.fill: parent; radius: 12; color: fiArea.containsMouse ? K.Estilo.rellenoHover : K.Estilo.rellenoSuave }
    Texto { anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter } text: fi.nombre; font.pixelSize: 12 }
    Rectangle {
      anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
      width: 34; height: 18; radius: 9
      color: fi.activo ? K.Estilo.activo : K.Estilo.rellenoFuerte
      Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
      Rectangle {
        width: 14; height: 14; radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: fi.activo ? parent.width - width - 2 : 2
        color: fi.activo ? K.Estilo.sobreActivo : Qt.rgba(1, 1, 1, 0.7)
        Behavior on x { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
      }
    }
    MouseArea { id: fiArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fi.pulsado() }
  }
  // Barrita de nivel (se puede arrastrar si "arrastrable")
  component Nivel: Item {
    id: nv
    property real valor: 0
    property bool arrastrable: false
    signal cambiado(real v)
    width: parent ? parent.width : 200; height: 18
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width; height: 6; radius: 3
      color: K.Estilo.barraPista
      Rectangle { height: parent.height; radius: 3; width: parent.width * Math.max(0, Math.min(1, nv.valor)); color: K.Estilo.activo }
    }
    Rectangle {
      visible: nv.arrastrable
      width: 14; height: 14; radius: 7
      anchors.verticalCenter: parent.verticalCenter
      x: (parent.width - width) * Math.max(0, Math.min(1, nv.valor))
      color: K.Estilo.activo
      scale: nvArea.pressed || nvArea.containsMouse ? 1.15 : 1
      Behavior on scale { NumberAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
    }
    MouseArea {
      id: nvArea
      enabled: nv.arrastrable
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      function poner(m) { nv.cambiado(Math.max(0, Math.min(1, m.x / width))) }
      onPressed: function(m) { poner(m) }
      onPositionChanged: function(m) { if (pressed) poner(m) }
      onWheel: function(w) { nv.cambiado(Math.max(0, Math.min(1, nv.valor + (w.angleDelta.y > 0 ? 0.05 : -0.05)))) }
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData
      readonly property bool aqui: vista.lateral.vistaPantalla === "" || vista.lateral.vistaPantalla === modelData.name
      visible: aqui && (vista.activa || vista.inflado > 0.001)
      anchors { top: true; bottom: true; left: true }
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 0
      implicitWidth: vista.lateral.grosor + vista.ancho + 16
      color: "transparent"
      WlrLayershell.namespace: "kaycabel-vista"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region { item: vista.activa ? burbuja : null }

      // Forma revelada (estilo Caelestia): sale como pancita a la altura del icono
      // y crece a lo ancho y a lo alto; al cerrar se encoge y se mete en la barra.
      readonly property real oy: Math.min(burbuja.height, Math.max(0, vista.lateral.vistaY - burbuja.y))
      readonly property real altoMin: Math.min(34, burbuja.height)
      readonly property real altoV: altoMin + (burbuja.height - altoMin) * vista.inflado
      readonly property real arribaV: burbuja.y + oy * (1 - altoV / Math.max(1, burbuja.height))
      readonly property real anchoV: vista.ancho * vista.inflado
      Extension {
        orilla: vista.lateral.grosor
        arriba: ventana.arribaV
        ancho: ventana.anchoV
        alto: ventana.altoV
        curva: 20 * Math.min(1, vista.inflado * 2.5)
        color: vista.lateral.colorVidrio
      }

      Rectangle {
        id: burbuja
        x: vista.lateral.grosor
        y: Math.round(Math.max(10, Math.min(ventana.height - height - 10, vista.lateral.vistaY - 34)))
        width: vista.ancho
        height: columna.implicitHeight + 28
        color: "transparent"
        Behavior on y { enabled: vista.inflado > 0.9; NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: K.Estilo.curva } }
        Behavior on height { enabled: vista.inflado > 0.9; NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
        HoverHandler { onHoveredChanged: vista.lateral.encimaVista = hovered }

        // Recorte con la forma revelada (el contenido no se mueve mientras crece)
        Item {
          id: recorte
          y: ventana.arribaV - burbuja.y
          width: ventana.anchoV
          height: ventana.altoV
          clip: true
        Column {
          id: columna
          opacity: vista.visibilidad
          x: 14; y: 14 - recorte.y
          width: vista.ancho - 28
          spacing: 10

          // Encabezado: icono grande en círculo, título y estado
          Item {
            width: parent.width; height: 44
            Rectangle {
              id: circulo
              width: 44; height: 44; radius: 22
              color: K.Estilo.rellenoFuerte
              Texto { anchors.centerIn: parent; text: vista.info.glifo; font.pixelSize: 20 }
            }
            Column {
              anchors { left: circulo.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
              Texto { width: parent.width; text: vista.info.titulo; font.pixelSize: 15; font.bold: true }
              Texto { width: parent.width; text: vista.info.sub; color: K.Estilo.textoTenue; font.pixelSize: 11 }
            }
          }

          // ---- Wi-Fi ----
          Column {
            visible: vista.ultima === "omarchy.network"
            width: parent.width
            spacing: 8
            Item {
              visible: !!vista.redActual
              width: parent.width; height: 16
              Texto { anchors.verticalCenter: parent.verticalCenter; text: "Señal"; color: K.Estilo.textoTenue; font.pixelSize: 11 }
              Nivel { anchors { left: parent.left; leftMargin: 52; right: porcSenal.left; rightMargin: 8 } valor: vista.senal / 100 }
              Texto { id: porcSenal; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: vista.senal + " %"; color: K.Estilo.textoTenue; font.pixelSize: 11 }
            }
            Texto {
              readonly property int otras: {
                var n = 0
                for (var i = 0; i < vista.redes.length; i++) if (vista.redes[i] && !vista.redes[i].connected) n++
                return n
              }
              visible: Networking.wifiEnabled && otras > 0
              width: parent.width
              text: otras === 1 ? "1 red más cerca" : otras + " redes más cerca"
              color: K.Estilo.textoApagado; font.pixelSize: 11
            }
            FilaInterruptor {
              nombre: "Wi-Fi"
              activo: Networking.wifiEnabled
              onPulsado: Quickshell.execDetached(["omarchy-network-wifi", Networking.wifiEnabled ? "off" : "on"])
            }
          }

          // ---- Bluetooth ----
          Column {
            visible: vista.ultima === "omarchy.bluetooth"
            width: parent.width
            spacing: 6
            Repeater {
              model: vista.conectados
              Rectangle {
                required property var modelData
                width: columna.width; height: 38; radius: 12
                color: K.Estilo.rellenoSuave
                Texto {
                  anchors { left: parent.left; leftMargin: 12; right: bateriaBt.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                  text: modelData.name || modelData.deviceName || "Dispositivo"
                  font.pixelSize: 12
                }
                Texto {
                  id: bateriaBt
                  anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                  text: modelData.batteryAvailable ? "\u{F0079} " + Math.round(modelData.battery * 100) + " %" : ""
                  color: K.Estilo.textoTenue; font.pixelSize: 11
                }
              }
            }
            FilaInterruptor {
              visible: !!vista.adaptador
              nombre: "Bluetooth"
              activo: !!vista.adaptador && vista.adaptador.enabled
              onPulsado: vista.adaptador.enabled = !vista.adaptador.enabled
            }
          }

          // ---- Volumen ----
          Column {
            visible: vista.ultima === "omarchy.audio"
            width: parent.width
            spacing: 8
            Texto {
              width: parent.width
              text: vista.salida ? (vista.salida.description || vista.salida.nickname || vista.salida.name || "") : "Sin salida de audio"
              color: K.Estilo.textoTenue; font.pixelSize: 11
            }
            Item {
              width: parent.width; height: 30
              K.Boton {
                id: botonMudo
                anchors.verticalCenter: parent.verticalCenter
                tam: 30; tamIcono: 15
                glifo: vista.silenciado ? "\u{F075F}" : "\u{F057E}"
                lleno: vista.silenciado
                onPulsado: if (vista.salida && vista.salida.audio) vista.salida.audio.muted = !vista.silenciado
              }
              Nivel {
                anchors { left: botonMudo.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
                arrastrable: true
                valor: vista.volumen
                onCambiado: function(v) { if (vista.salida && vista.salida.audio) { vista.salida.audio.volume = v; if (v > 0) vista.salida.audio.muted = false } }
              }
            }
          }

          // ---- Batería ----
          Column {
            visible: vista.ultima === "omarchy.power"
            width: parent.width
            spacing: 8
            Nivel { valor: vista.porcentaje / 100 }
            Texto { text: "Modo de energía"; color: K.Estilo.textoTenue; font.pixelSize: 11 }
            Row {
              spacing: 6
              Repeater {
                model: [
                  { nombre: "Ahorro", perfil: PowerProfile.PowerSaver },
                  { nombre: "Normal", perfil: PowerProfile.Balanced },
                  { nombre: "Rápido", perfil: PowerProfile.Performance }
                ]
                K.Chip {
                  required property var modelData
                  visible: modelData.perfil !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                  nombre: modelData.nombre
                  activo: PowerProfiles.profile === modelData.perfil
                  onPulsado: PowerProfiles.profile = modelData.perfil
                }
              }
            }
          }

          Texto {
            width: parent.width
            text: "Clic en el icono para ver todo"
            color: K.Estilo.textoApagado; font.pixelSize: 10
            horizontalAlignment: Text.AlignHCenter
          }
        }
        }
      }
    }
  }
}
