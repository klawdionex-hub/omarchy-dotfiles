import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kaycabel.estilo" as K

// Buscador de fondos (Wallhaven) dentro del menú de personalización.
// Solo contenido apto (purity=100), tamaño mínimo de la pantalla, filtros de
// tono (gris, oscuro, claro) y tipo (anime, general). Solo usa internet
// mientras está abierto; 24 miniaturas por página. Clic = se descarga a
// ~/Pictures/Fondos/agregados y se pone (~/.local/bin/fondo-wallhaven).
Rectangle {
  id: bus
  required property var principal
  property bool abierto: false
  signal cerrar()

  width: 760
  height: 560
  radius: 22
  color: menu.vidrio
  visible: opacity > 0.01
  opacity: abierto ? 1 : 0
  scale: abierto ? 1 : 0.98
  transformOrigin: Item.TopLeft
  Behavior on scale { NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: K.Estilo.curva } }
  Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }

  // ---- Estado de la búsqueda ----
  property string consulta: ""
  property string tono: "bn"            // "bn" = blanco y negro, "" = todos
  property string tipo: "110"           // 110 todo, 010 anime, 100 general
  property int pagina: 1
  property int ultima: 1
  property var resultados: []
  property bool cargando: false
  property string error: ""
  property string poniendo: ""          // id que se está descargando

  readonly property var tonos: [
    { n: "Blanco y negro", v: "bn" }, { n: "Oscuros", v: "000000" },
    { n: "Claros", v: "ffffff" }, { n: "Todos", v: "" }
  ]
  readonly property var tipos: [
    { n: "Todo", v: "110" }, { n: "Anime", v: "010" }, { n: "General", v: "100" }
  ]

  function buscar(reiniciar) {
    if (cargando) return
    if (reiniciar) { pagina = 1; resultados = []; rejilla.currentIndex = -1 }
    cargando = true
    error = ""
    var q = consulta.trim()
    // Blanco y negro: la etiqueta "monochrome" de Wallhaven (el filtro de color
    // solo pide que el color aparezca, y dejaba pasar fotos de colores)
    var bn = tono === "bn"
    var qq = bn ? (q !== "" ? q + " +monochrome" : "+monochrome") : q
    var url = "https://wallhaven.cc/api/v1/search?purity=100&atleast=1366x768"
      + "&categories=" + tipo
      + (tono !== "" && !bn ? "&colors=" + tono : "")
      + (qq !== "" ? "&q=" + encodeURIComponent(qq) : "")
      + (q !== "" ? "&sorting=relevance" : "&sorting=toplist&topRange=" + (bn ? "1y" : "1M"))
      + "&page=" + pagina
    var x = new XMLHttpRequest()
    x.onreadystatechange = function() {
      if (x.readyState !== XMLHttpRequest.DONE) return
      bus.cargando = false
      if (x.status !== 200) { bus.error = "No se pudo conectar con Wallhaven."; return }
      try {
        var d = JSON.parse(x.responseText)
        var nuevos = (d.data || []).filter(function(i) {
          return i && typeof i.path === "string" && /^https:\/\/w\.wallhaven\.cc\/full\//.test(i.path)
        }).map(function(i) { return { id: i.id, mini: i.thumbs.small, ruta: i.path, res: i.resolution } })
        // Al sumar fondos la lista se rehace: conservar la selección y el desplazamiento
        var indice = rejilla.currentIndex, y = rejilla.contentY, conFoco = rejilla.activeFocus
        bus.resultados = bus.resultados.concat(nuevos)
        if (indice >= 0) { rejilla.currentIndex = indice; rejilla.contentY = y; if (conFoco) rejilla.forceActiveFocus() }
        bus.ultima = d.meta ? d.meta.last_page : 1
        if (bus.resultados.length === 0) bus.error = "Sin resultados. Prueba otra palabra o quita el filtro de tono."
      } catch (e) { bus.error = "Respuesta inesperada de Wallhaven." }
    }
    x.open("GET", url)
    x.send()
  }

  function poner(i) {
    var r = resultados[i]
    if (!r) return
    poniendo = r.id
    limpiar.restart()
    principal.ejecutar([Quickshell.env("HOME") + "/.local/bin/fondo-wallhaven", r.ruta])
  }
  function cargarMas() {
    if (resultados.length > 0 && pagina < ultima && !cargando) { pagina += 1; buscar(false) }
  }

  onAbiertoChanged: {
    if (abierto) {
      if (resultados.length === 0) buscar(true)
      campo.forceActiveFocus()
    }
  }

  MouseArea { anchors.fill: parent }   // los clics dentro no cierran el menú

  Column {
    x: 18; y: 16
    width: parent.width - 36
    spacing: 12

    // ---- Encabezado: título, búsqueda y cerrar ----
    Item {
      width: parent.width
      height: 38
      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Texto { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; font.pixelSize: 18 }
        Texto { anchors.verticalCenter: parent.verticalCenter; text: "Buscar fondos"; font.pixelSize: 15; font.bold: true }
      }
      Rectangle {
        x: 170
        width: parent.width - 170 - 46
        height: 36
        radius: 18
        color: Qt.rgba(1, 1, 1, campo.activeFocus ? 0.12 : 0.07)
        Texto { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; font.pixelSize: 14; color: bus.principal.tenue }
        TextInput {
          id: campo
          x: 38
          width: parent.width - 52
          anchors.verticalCenter: parent.verticalCenter
          color: Commons.Color.foreground
          font.family: Style.font.family
          font.pixelSize: 13
          clip: true
          selectByMouse: true
          maximumLength: 80
          onAccepted: { bus.consulta = text; bus.buscar(true) }
          Keys.onEscapePressed: bus.cerrar()
          // Flecha abajo: pasar a los fondos y moverse con las flechas
          Keys.onDownPressed: if (bus.resultados.length > 0) { rejilla.forceActiveFocus(); if (rejilla.currentIndex < 0) rejilla.currentIndex = 0 }
          Keys.onTabPressed: if (bus.resultados.length > 0) { rejilla.forceActiveFocus(); if (rejilla.currentIndex < 0) rejilla.currentIndex = 0 }
          Texto {
            visible: campo.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: "Escribe y presiona Enter: bosque, noche, anime…"
            color: bus.principal.tenue
            font.pixelSize: 12
          }
        }
      }
      K.Boton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        glifo: "\u{F0156}"
        onPulsado: bus.cerrar()
      }
    }

    // ---- Filtros ----
    Row {
      spacing: 6
      Repeater {
        model: bus.tonos
        K.Chip { required property var modelData; nombre: modelData.n; activo: bus.tono === modelData.v; onPulsado: { bus.tono = modelData.v; bus.buscar(true) } }
      }
      Item { width: 14; height: 1 }
      Repeater {
        model: bus.tipos
        K.Chip { required property var modelData; nombre: modelData.n; activo: bus.tipo === modelData.v; onPulsado: { bus.tipo = modelData.v; bus.buscar(true) } }
      }
    }

    // ---- Resultados ----
    Item {
      width: parent.width
      height: bus.height - 16 - 38 - 12 - 30 - 12 - 16

      Texto {
        anchors.centerIn: parent
        visible: bus.resultados.length === 0
        text: bus.cargando ? "Buscando…" : bus.error
        color: bus.principal.tenue
        font.pixelSize: 13
      }

      GridView {
        id: rejilla
        anchors.fill: parent
        visible: bus.resultados.length > 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: width / 4
        cellHeight: cellWidth * 0.66
        model: bus.resultados
        cacheBuffer: 0
        currentIndex: -1
        keyNavigationEnabled: true
        highlightMoveDuration: K.Estilo.dur(K.Estilo.normal)
        // Flechas: moverse; Enter: poner; Re Pág/Av Pág: saltar; arriba en la primera fila: volver a la búsqueda
        Keys.onReturnPressed: bus.poner(currentIndex)
        Keys.onEnterPressed: bus.poner(currentIndex)
        Keys.onEscapePressed: bus.cerrar()
        Keys.onUpPressed: function(e) { if (currentIndex < 4) campo.forceActiveFocus(); else moveCurrentIndexUp() }
        Keys.onPressed: function(e) {
          var porPagina = Math.max(4, Math.floor(height / cellHeight) * 4)
          if (e.key === Qt.Key_PageDown) { currentIndex = Math.min(count - 1, currentIndex + porPagina); e.accepted = true }
          else if (e.key === Qt.Key_PageUp) { currentIndex = Math.max(0, currentIndex - porPagina); e.accepted = true }
          else if (e.key === Qt.Key_Home) { currentIndex = 0; e.accepted = true }
          else if (e.key === Qt.Key_End) { currentIndex = count - 1; e.accepted = true }
        }
        // Cerca del final (con mouse o con flechas) se cargan más fondos
        onAtYEndChanged: if (atYEnd) bus.cargarMas()
        onCurrentIndexChanged: if (currentIndex >= count - 4) bus.cargarMas()

        delegate: Item {
          id: celda
          required property var modelData
          width: rejilla.cellWidth
          height: rejilla.cellHeight
          required property int index
          HoverHandler { id: sobre }
          readonly property bool elegida: rejilla.activeFocus && rejilla.currentIndex === index
          readonly property bool resaltada: sobre.hovered || elegida

          Item {
            id: marco
            anchors.fill: parent
            anchors.margins: 5
            scale: celda.elegida ? 1.05 : (sobre.hovered ? 1.03 : 1)
            Behavior on scale { NumberAnimation { duration: Style.duration(140); easing.type: K.Estilo.curva } }
            Rectangle { anchors.fill: parent; radius: 12; color: K.Estilo.rellenoSuave }
            Image {
              id: img
              anchors.fill: parent
              visible: false
              source: celda.modelData.mini
              sourceSize: Qt.size(300, 200)
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              layer.enabled: true
            }
            Rectangle { id: msk; anchors.fill: parent; radius: 12; visible: false; layer.enabled: true }
            MultiEffect { anchors.fill: parent; source: img; maskEnabled: true; maskSource: msk; visible: img.status === Image.Ready }
            // Resolución y estado al pasar el mouse
            Rectangle {
              visible: celda.resaltada || bus.poniendo === celda.modelData.id
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
              height: 24
              radius: 12
              color: K.Estilo.velo
              Texto {
                anchors.centerIn: parent
                text: bus.poniendo === celda.modelData.id ? "Descargando…" : (celda.elegida ? "\u{F0311}  " + celda.modelData.res : celda.modelData.res)
                font.pixelSize: 11
              }
            }
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { rejilla.currentIndex = celda.index; bus.poner(celda.index) }
          }
        }
      }
    }
  }

  Timer { id: limpiar; interval: 4000; onTriggered: bus.poniendo = "" }

  Texto {
    anchors { right: parent.right; bottom: parent.bottom; rightMargin: 20; bottomMargin: 8 }
    text: "wallhaven.cc · solo contenido apto"
    color: bus.principal.tenue
    font.pixelSize: 10
    opacity: 0.7
  }
}
