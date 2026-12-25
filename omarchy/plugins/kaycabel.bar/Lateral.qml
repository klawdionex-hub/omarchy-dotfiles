import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../kaycabel.estilo" as K

// Barra lateral izquierda estilo Caelestia (2026-12-22).
// Invisible: solo una tira de 2 px en la orilla izquierda. Al llevar el mouse
// ahí aparece (desvanecido suave) una barra de vidrio con la canción que suena
// escrita en vertical y, abajo, los iconos que antes estaban en la esquina
// superior derecha (bandeja, agentes, Bluetooth, volumen, Wi-Fi, batería...).
// Se queda mientras el mouse esté encima o haya un panel suyo abierto.
// Los widgets son los mismos de Omarchy: reciben una "barra" que dice estar a
// la izquierda, así sus tarjetas salen hacia la derecha de esta barra.
Item {
  id: lateral

  required property var bar

  // Lo que había en la esquina superior derecha (respaldo: ~/.escritorio-respaldos/barra-derecha-*)
  readonly property var widgetsLateral: [
    "omarchy.tray", "superwhisper.panel", "omarchy.camera", "omarchy.keyboard-layout",
    "omarchy.agents", "omarchy.bluetooth", "omarchy.mv7plus", "omarchy.audio",
    "omarchy.network", "omarchy.monitor", "omarchy.power"
  ]

  // Lo que escondiste desde Personalización → Barra lateral (Menu.qml de kaycabel.widgets)
  property var ocultos: ({})
  FileView {
    path: Quickshell.env("HOME") + "/.local/state/kaycabel-lateral/ajustes.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { try { var d = JSON.parse(text()); lateral.ocultos = d && d.ocultos ? d.ocultos : ({}) } catch (e) {} }
  }
  readonly property var widgetsVisibles: widgetsLateral.filter(function(id) { return !lateral.ocultos[id] })

  readonly property int grosor: 34
  readonly property int radio: 14
  readonly property color colorVidrio: Qt.rgba(Commons.Color.popups.background.r, Commons.Color.popups.background.g,
    Commons.Color.popups.background.b, bar.tonoVidrio !== undefined ? bar.tonoVidrio : 0.48)

  // Bandeja de notificaciones (Bandeja.qml), abierta desde la campanita de la burbuja
  property bool bandejaAbierta: false
  property string bandejaPantalla: ""
  property bool encimaBarra: false
  Connections {
    target: lateral.bar
    function onActivePopoutChanged() { if (lateral.bar.activePopout) { lateral.bandejaAbierta = false; lateral.cerrarVista() } }
  }
  Bandeja { lateral: lateral; bar: lateral.bar }

  // Vista previa (VistaApp.qml para apps, VistaAjuste.qml para Wi-Fi, Bluetooth,
  // volumen y batería): 1 s con el cursor encima. Ids de ajustes: "ajuste:<widget>"
  property string vistaId: ""
  property real vistaY: 0
  property string vistaPantalla: ""
  property bool encimaVista: false
  property bool encimaIcono: false
  property string candidatoId: ""
  property real candidatoY: 0
  readonly property var vistaDatos: {
    if (vistaId === "") return null
    for (var i = 0; i < appsAbiertas.length; i++) if (appsAbiertas[i].id === vistaId) return appsAbiertas[i]
    return null
  }
  function pedirVista(id, y, pantalla) {
    if (ocultos["vista"] || bandejaAbierta || panelPropio) return
    encimaIcono = true
    cerrarVistaTimer.stop()
    vistaPantalla = pantalla
    if (vistaId !== "") { vistaId = id; vistaY = y; return }     // ya abierta: cambia al momento
    candidatoId = id; candidatoY = y
    esperaVista.restart()
  }
  function soltarVista() {
    encimaIcono = false
    esperaVista.stop()
    if (vistaId !== "") cerrarVistaTimer.restart()
  }
  function cerrarVista() { esperaVista.stop(); vistaId = "" }
  readonly property string vistaAjuste: vistaId.indexOf("ajuste:") === 0 ? vistaId.slice(7) : ""
  readonly property var conVistaAjuste: ["omarchy.network", "omarchy.bluetooth", "omarchy.audio", "omarchy.power"]
  Timer { id: esperaVista; interval: 1000; onTriggered: { lateral.vistaY = lateral.candidatoY; lateral.vistaId = lateral.candidatoId } }
  Timer { id: cerrarVistaTimer; interval: 350; onTriggered: if (!lateral.encimaVista && !lateral.encimaIcono) lateral.vistaId = "" }
  onEncimaVistaChanged: if (!encimaVista && !encimaIcono && vistaId !== "") cerrarVistaTimer.restart()
  onBandejaAbiertaChanged: if (bandejaAbierta) cerrarVista()
  VistaApp { lateral: lateral; bar: lateral.bar }
  VistaAjuste { lateral: lateral; bar: lateral.bar }

  // Panel abierto de un widget de esta barra (para no cerrarla y para que la barra de arriba no se encienda)
  readonly property bool panelPropio: !!bar.activePopout && bar.esLateral(bar.activePopout)

  // "Barra" que reciben los widgets de Omarchy: todo igual que la de arriba,
  // pero a la izquierda y en vertical.
  QtObject {
    id: barraIzq
    readonly property var shell: lateral.bar.shell
    readonly property color foreground: lateral.bar.foreground
    readonly property color barForeground: lateral.bar.foreground
    readonly property color background: lateral.bar.background
    readonly property color urgent: lateral.bar.urgent
    readonly property string fontFamily: lateral.bar.fontFamily
    readonly property string position: "left"
    readonly property bool vertical: true
    readonly property bool barHidden: false
    readonly property bool sessionLocked: lateral.bar.sessionLocked
    readonly property int barSize: lateral.grosor
    readonly property bool transparent: true
    readonly property bool foregroundAnimationEnabled: lateral.bar.foregroundAnimationEnabled
    readonly property var activePopout: lateral.bar.activePopout
    readonly property var clickTargets: lateral.bar.clickTargets
    readonly property var layoutConfig: ({ tray: [] })
    readonly property bool traySectionDragActive: false
    readonly property bool traySectionPopoutOpen: false
    function barSizeFor(screenName) { return lateral.grosor }
    function requestPopout(owner) { lateral.bar.requestPopout(owner) }
    function releasePopout(owner) { lateral.bar.releasePopout(owner) }
    function notePopoutCard(card) { lateral.bar.notePopoutCard(card) }
    function popoutCardFor(owner) { return null }
    function switchPanelFrom(owner, direction) { return false }
    function targetBelongsToWindow(target, window) { return lateral.bar.targetBelongsToWindow(target, window) }
    function moduleWidgets(pluginId) { return lateral.bar.moduleWidgets(pluginId) }
    function showTooltip(target, text) { lateral.bar.showTooltip(target, text) }
    function hideTooltip(target) { lateral.bar.hideTooltip(target) }
    function run(command) { lateral.bar.run(command) }
  }

  Component {
    id: apiTerceros
    PluginBarApi { }
  }

  // Para widgets que no son de Omarchy (Superwhisper): su propio API, a la izquierda.
  function apiPara(id) {
    var b = lateral.bar
    var api = apiTerceros.createObject(lateral, {
      pluginId: id,
      moduleName: id,
      shell: b.shell ? b.shell.pluginShellForBarEntry(id, id) : null,
      position: "left",
      vertical: true,
      barSize: lateral.grosor,
      transparent: true,
      _showTooltip: function(target, text) { b.showTooltip(target, text) },
      _hideTooltip: function(target) { b.hideTooltip(target) },
      _registerClickTarget: function(target) { b.registerPluginClickTarget(id, target) },
      _unregisterClickTarget: function(target) { b.unregisterPluginClickTarget(id, target) },
      _requestPopout: function(owner) { b.requestPluginPopout(id, owner) },
      _releasePopout: function(owner) { b.releasePluginPopout(id, owner) },
      _switchPanelFrom: function(owner, direction) { return false },
      _notePopoutCard: function(card) { b.notePopoutCard(card) },
      _popoutCardFor: function(owner) { return null },
      _targetBelongsToWindow: function(target, window) { return b.targetBelongsToWindow(target, window) },
      _moduleWidgets: function(requestedId) { return [] },
      _run: function(command) { b.run(command) }
    })
    if (!api) return null
    api.foreground = Qt.binding(function() { return b.foreground })
    api.barForeground = Qt.binding(function() { return b.foreground })
    api.background = Qt.binding(function() { return b.background })
    api.urgent = Qt.binding(function() { return b.urgent })
    api.fontFamily = Qt.binding(function() { return b.fontFamily })
    api.activePopout = Qt.binding(function() { return b.activePopout })
    return api
  }

  // Canción que suena (la que está tocando; si ninguna, la primera)
  readonly property var reproductor: {
    var lista = Mpris.players ? Mpris.players.values : []
    for (var i = 0; i < lista.length; i++) if (lista[i].isPlaying) return lista[i]
    return lista.length > 0 ? lista[0] : null
  }
  readonly property string textoCancion: {
    var p = reproductor
    if (!p || !p.trackTitle) return ""
    var t = p.trackTitle + (p.trackArtist ? " – " + p.trackArtist : "")
    return (p.isPlaying ? "" : "(En pausa)  ") + t
  }

  // Iconos del tema de Omarchy (grises), como los del dock: nombre -> archivo
  property var iconosTema: ({})
  property var iconosNuevos: ({})
  Process {
    id: buscarIconos
    running: true
    command: ["bash", "-c", "find \"${XDG_DATA_HOME:-$HOME/.local/share}/icons\" \"$HOME/.icons\" -path '*/apps/*' \\( -name '*.svg' -o -name '*.png' \\) 2>/dev/null"]
    stdout: SplitParser {
      onRead: function(linea) {
        var f = linea.slice(linea.lastIndexOf("/") + 1)
        var n = f.slice(0, f.lastIndexOf("."))
        if (n && lateral.iconosNuevos[n] === undefined) lateral.iconosNuevos[n] = linea
      }
    }
    onExited: lateral.iconosTema = lateral.iconosNuevos
  }
  function iconoGris(nombres) {
    var mapa = lateral.iconosTema
    for (var i = 0; i < nombres.length; i++) {
      var n = String(nombres[i] || "")
      if (!n) continue
      if (n.charAt(0) === "/") return "file://" + n
      if (mapa[n]) return "file://" + mapa[n]
    }
    for (var j = 0; j < nombres.length; j++) {
      var t = Quickshell.iconPath(String(nombres[j] || ""), true)
      if (t.length > 0) return t
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  // Ir a una ventana sin que Hyprland mande el cursor al centro de ella: se apaga
  // el salto del cursor solo durante el cambio y se vuelve a prender después.
  function irA(direccion) {
    if (!direccion) return
    Quickshell.execDetached(["hyprctl", "eval",
      "hl.config({ cursor = { no_warps = true } }); hl.dispatch(hl.dsp.focus({ window = 'address:" + direccion + "' }))"])
    restaurarSalto.restart()
  }
  Timer {
    id: restaurarSalto
    interval: 700
    onTriggered: Quickshell.execDetached(["hyprctl", "eval", "hl.config({ cursor = { no_warps = false } })"])
  }

  // Apps abiertas, una por app (la ventana más reciente al frente)
  readonly property var appsAbiertas: {
    var lista = Hyprland.toplevels ? Hyprland.toplevels.values : []
    var grupos = []
    var porId = {}
    for (var i = 0; i < lista.length; i++) {
      var t = lista[i].wayland
      if (!t || !t.appId || t.parent) continue
      var id = String(t.appId)
      if (!porId[id]) {
        var e = DesktopEntries.heuristicLookup(id)
        porId[id] = { id: id, icono: e && e.icon ? e.icon : id, nombre: e && e.name ? e.name : id, ventanas: [], direcciones: [], escritorios: [] }
        grupos.push(porId[id])
      }
      porId[id].ventanas.push(t)
      porId[id].escritorios.push(lista[i].workspace ? lista[i].workspace.id : -1)
      var dir = String(lista[i].address || "")
      porId[id].direcciones.push(dir.indexOf("0x") === 0 ? dir : "0x" + dir)
    }
    return grupos
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: ventana
      required property var modelData
      screen: modelData

      // Abierta: mouse encima, o un panel suyo abierto, o un menú de la bandeja abierto
      property bool encima: false
      onEncimaChanged: lateral.encimaBarra = encima
      readonly property bool menuAbierto: {
        for (var i = 0; i < repetidor.count; i++) {
          var c = repetidor.itemAt(i)
          var it = c ? c.widget : null
          if (it && (it.trayMenuOpen === true || it.managePopupOpen === true)) return true
        }
        return false
      }
      readonly property bool mostrar: encima || lateral.panelPropio || menuAbierto || lateral.bandejaAbierta || lateral.vistaId !== ""
      property bool abierta: false
      onMostrarChanged: {
        if (mostrar) { cerrar.stop(); abierta = true }
        else cerrar.restart()
      }
      Timer { id: cerrar; interval: 450; onTriggered: if (!ventana.mostrar) ventana.abierta = false }

      anchors { top: true; bottom: true; left: true }
      // Respeta la barra de arriba: empieza debajo de ella
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 0
      implicitWidth: lateral.grosor
      color: "transparent"
      WlrLayershell.namespace: "kaycabel-lateral"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      // Cerrada solo recibe el mouse en la tira de 2 px de la orilla
      mask: Region { item: ventana.abierta ? contenido : tira }

      Item { id: tira; x: 0; y: 0; width: 2; height: parent.height }

      // Cerrada: puntito en la orilla, a la altura de la campanita, si hay notificaciones sin ver
      Rectangle {
        x: 1; y: 8 + 28 * 2 + 12
        width: 4; height: 4; radius: 2
        color: K.Estilo.activo
        opacity: !ventana.abierta && lateral.bar.avisos.sinLeer > 0 ? 0.8 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
      }

      // Cerrada: el mouse debe quedarse un momento en la orilla para abrirla
      // (así no estorba al usar la orilla de las ventanas).
      Timer { id: espera; interval: 300; onTriggered: ventana.encima = true }
      HoverHandler {
        onHoveredChanged: {
          if (!hovered) { espera.stop(); ventana.encima = false }
          else if (ventana.abierta) ventana.encima = true
          else espera.restart()
        }
      }

      Item {
        id: contenido
        anchors.fill: parent
        opacity: ventana.abierta ? 1 : 0
        visible: opacity > 0.001
        Behavior on opacity { NumberAnimation { duration: Style.duration(ventana.abierta ? 180 : 160); easing.type: K.Estilo.curva } }
        transform: Translate {
          x: ventana.abierta ? 0 : -6
          Behavior on x { NumberAnimation { duration: Style.duration(180); easing.type: K.Estilo.curva } }
        }

        // Vidrio pegado a la orilla, esquinas redondas solo del lado derecho
        Item {
          anchors.fill: parent
          clip: true
          Rectangle {
            x: -lateral.radio; y: 0
            width: parent.width + lateral.radio; height: parent.height
            radius: lateral.radio
            color: lateral.colorVidrio
          }
        }

        // Burbujita de accesos (2026-12-25), como la cápsula de Caelestia:
        // personalización, terminal y notificaciones (la campanita con su número).
        component BotonBurbuja: Item {
          id: bb
          property string glifo: ""
          property bool marcado: false
          property int numero: 0
          signal pulsado()
          width: 28; height: 28
          Rectangle {
            anchors.fill: parent; anchors.margins: 1
            radius: 13
            color: bb.marcado ? Qt.rgba(1, 1, 1, 0.28) : (bbArea.containsMouse ? K.Estilo.rellenoFuerte : "transparent")
            Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
          }
          Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: bb.glifo
            color: lateral.bar.foreground
            font.family: lateral.bar.fontFamily
            font.pixelSize: 15
          }
          Rectangle {
            visible: bb.numero > 0
            anchors { right: parent.right; top: parent.top; rightMargin: -1; topMargin: 0 }
            height: 12; width: Math.max(12, cuentaBb.implicitWidth + 6); radius: 6
            color: K.Estilo.activo
            Text {
              id: cuentaBb
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: bb.numero > 9 ? "9+" : String(bb.numero)
              color: K.Estilo.sobreActivo
              font.family: lateral.bar.fontFamily
              font.pixelSize: 8
              font.bold: true
            }
          }
          MouseArea {
            id: bbArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: bb.pulsado()
          }
        }
        Rectangle {
          id: botonMenu
          anchors { top: parent.top; topMargin: 8; horizontalCenter: parent.horizontalCenter }
          width: 28; height: columnaBurbuja.implicitHeight
          radius: 14
          color: K.Estilo.rellenoHover
          Column {
            id: columnaBurbuja
            BotonBurbuja {
              glifo: "\u{F0279}"
              onPulsado: Quickshell.execDetached(["omarchy-shell", "-q", "kaycabel.widgets", "toggle"])
            }
            BotonBurbuja {
              glifo: "\u{F018D}"
              onPulsado: Quickshell.execDetached(["xdg-terminal-exec"])
            }
            BotonBurbuja {
              glifo: lateral.bar.avisos.silencio ? "\u{F009B}" : "\u{F009A}"
              numero: lateral.bar.avisos.sinLeer
              marcado: lateral.bandejaAbierta
              onPulsado: {
                lateral.bandejaPantalla = ventana.modelData.name
                lateral.bandejaAbierta = !lateral.bandejaAbierta
              }
            }
          }
        }

        // Canción en vertical (de arriba hacia abajo), como en Caelestia. Clic: pestaña Música del tablero.
        Item {
          id: zonaCancion
          visible: lateral.textoCancion !== "" && !lateral.ocultos["cancion"]
          anchors { top: botonMenu.bottom; topMargin: 10; horizontalCenter: parent.horizontalCenter }
          width: lateral.grosor
          readonly property real largoMax: Math.max(40, contenido.espacioMedio - (apps.visible ? apps.height + 12 : 0))
          height: Math.min(largoMax, textoMedido.implicitWidth)
          Text {
            id: textoMedido
            visible: false
            text: lateral.textoCancion
            font.family: lateral.bar.fontFamily
            font.pixelSize: 12
          }
          Text {
            width: zonaCancion.height
            height: zonaCancion.width
            anchors.centerIn: parent
            rotation: 90
            text: lateral.textoCancion
            textFormat: Text.PlainText
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            color: lateral.bar.foreground
            font.family: lateral.bar.fontFamily
            font.pixelSize: 12
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              lateral.bar.tableroPantalla = ventana.modelData.name
              lateral.bar.tableroPedir(1)
            }
          }
        }

        // Apps abiertas (antes crecían el dock); clic para ir a ella, otra vez para la siguiente ventana
        // Espacio entre la burbuja de arriba y la de abajo (lo reparten la canción y las apps)
        readonly property real espacioMedio: Math.max(0, (iconos.y - 4 - 10) - (botonMenu.y + botonMenu.height + 10))
        Item {
          id: apps
          visible: lateral.appsAbiertas.length > 0 && !lateral.ocultos["apps"]
          anchors { bottom: separador.top; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
          width: lateral.grosor
          readonly property int n: lateral.appsAbiertas.length
          readonly property real natural: n * 30 + Math.max(0, n - 1) * 2
          // La canción se queda con al menos 70 px; si las apps no caben, se recorren con flechitas
          readonly property real disponible: Math.max(64, contenido.espacioMedio - (zonaCancion.visible ? 82 : 0))
          readonly property bool desborda: natural > disponible
          height: Math.min(natural, disponible)
          Behavior on height { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }

          component Flechita: Item {
            id: fl
            property string glifo: ""
            property bool puede: true
            signal pulsado()
            width: lateral.grosor; height: 16
            visible: apps.desborda
            opacity: puede ? (flArea.containsMouse ? 1 : 0.6) : 0.2
            Behavior on opacity { NumberAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
            Text {
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: fl.glifo
              color: lateral.bar.foreground
              font.family: lateral.bar.fontFamily
              font.pixelSize: 14
            }
            MouseArea { id: flArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (fl.puede) fl.pulsado() }
          }
          NumberAnimation { id: deslizar; target: listaApps; property: "contentY"; duration: K.Estilo.dur(K.Estilo.suave); easing.type: K.Estilo.curva }
          function mover(d) {
            deslizar.stop()
            deslizar.to = Math.max(0, Math.min(listaApps.contentHeight - listaApps.height, listaApps.contentY + d))
            deslizar.start()
          }

          Flechita {
            id: flechaArriba
            anchors.top: parent.top
            glifo: "\u{F0143}"
            puede: !listaApps.atYBeginning
            onPulsado: apps.mover(-96)
          }
          ListView {
            id: listaApps
            anchors { top: apps.desborda ? flechaArriba.bottom : parent.top; bottom: apps.desborda ? flechaAbajo.top : parent.bottom }
            width: lateral.grosor
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            interactive: apps.desborda
            model: lateral.appsAbiertas
            delegate:
            Item {
              id: app
              required property var modelData
              readonly property bool activa: {
                for (var i = 0; i < modelData.ventanas.length; i++) if (modelData.ventanas[i].activated) return true
                return false
              }
              width: lateral.grosor; height: 30
              Rectangle {
                anchors.centerIn: parent
                width: 28; height: 28; radius: 8
                color: appArea.containsMouse ? K.Estilo.rellenoFuerte : (app.activa ? K.Estilo.rellenoHover : "transparent")
              }
              // Marca de la app enfocada, pegada a la orilla
              Rectangle {
                x: 0; anchors.verticalCenter: parent.verticalCenter
                width: 3; height: app.activa ? 16 : (app.modelData.ventanas.length > 1 ? 6 : 0)
                radius: 1.5
                color: Qt.rgba(0.88, 0.88, 0.88, app.activa ? 1 : 0.5)
                Behavior on height { NumberAnimation { duration: K.Estilo.dur(K.Estilo.normal); easing.type: K.Estilo.curva } }
              }
              Image {
                anchors.centerIn: parent
                width: 22; height: 22
                sourceSize: Qt.size(44, 44)
                // Los mismos iconos grises del tema que usa el dock (~/.local/share/icons primero)
                source: lateral.iconoGris([app.modelData.icono, app.modelData.id])
                smooth: true
                asynchronous: true
              }
              MouseArea {
                id: appArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // 1.5 s encima sin clic: vista previa en burbuja
                onContainsMouseChanged: {
                  if (containsMouse) lateral.pedirVista(app.modelData.id, app.mapToItem(null, 0, app.height / 2).y, ventana.modelData.name)
                  else lateral.soltarVista()
                }
                onClicked: {
                  lateral.cerrarVista()
                  var v = app.modelData.ventanas
                  var k = 0
                  for (var i = 0; i < v.length; i++) if (v[i].activated) { k = (i + 1) % v.length; break }
                  lateral.irA(app.modelData.direcciones[k])
                }
              }
            }
          }
          Flechita {
            id: flechaAbajo
            anchors.bottom: parent.bottom
            glifo: "\u{F0140}"
            puede: !listaApps.atYEnd
            onPulsado: apps.mover(96)
          }
        }

        Rectangle {
          id: separador
          // La burbuja de abajo ya separa las apps de los iconos
          visible: false
          anchors { bottom: iconos.top; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
          width: 16; height: apps.visible ? 1 : 0
          color: Qt.rgba(1, 1, 1, 0.18)
        }

        // Burbuja de abajo (2026-12-25): la misma cápsula que la de arriba, con los iconos
        Rectangle {
          visible: iconos.height > 0
          anchors { top: iconos.top; topMargin: -4; bottom: iconos.bottom; bottomMargin: -4; horizontalCenter: parent.horizontalCenter }
          width: 28
          radius: 14
          color: K.Estilo.rellenoHover
        }

        // Iconos de la antigua esquina superior derecha, abajo
        Column {
          id: iconos
          anchors { bottom: parent.bottom; bottomMargin: 12; horizontalCenter: parent.horizontalCenter }
          spacing: 2

          Repeater {
            id: repetidor
            model: lateral.widgetsVisibles

            Item {
              id: celda
              required property string modelData
              readonly property var registro: {
                var w = lateral.bar.barWidgetRegistry.widgets
                return w[modelData] || null
              }
              readonly property bool propio: {
                var m = lateral.bar.barWidgetRegistry.metadataFor(modelData)
                return !!m && m.firstParty === true
              }
              readonly property var widget: carga.item

              width: lateral.grosor
              // (sin "visible" propio: el del widget hereda el de la celda y se trabaría)
              height: widget && widget.visible ? widget.implicitHeight : 0

              // Bolita que se ilumina al pasar el cursor (como en las apps)
              Rectangle {
                anchors.centerIn: parent
                width: 26; height: Math.min(26, parent.height)
                radius: 13
                color: sobreCelda.hovered && celda.height > 0 ? K.Estilo.rellenoFuerte : "transparent"
                Behavior on color { ColorAnimation { duration: K.Estilo.dur(K.Estilo.rapida) } }
              }
              // 1 s encima: vista previa de Wi-Fi, Bluetooth, volumen o batería
              HoverHandler {
                id: sobreCelda
                onHoveredChanged: {
                  if (lateral.conVistaAjuste.indexOf(celda.modelData) < 0) return
                  if (hovered) lateral.pedirVista("ajuste:" + celda.modelData, celda.mapToItem(null, 0, celda.height / 2).y, ventana.modelData.name)
                  else lateral.soltarVista()
                }
              }

              Loader {
                id: carga
                anchors.horizontalCenter: parent.horizontalCenter
                width: lateral.grosor
                height: item ? item.implicitHeight : 0
                active: !!celda.registro
                sourceComponent: celda.registro ? celda.registro.component : null
                onLoaded: {
                  celda.preparar()
                  Qt.callLater(celda.preparar)
                }
              }

              property var api: null
              function preparar() {
                var t = carga.item
                if (!t) return
                if ("fixedEdge" in t) t.fixedEdge = "end"
                if ("inTraySection" in t) t.inTraySection = false
                if ("bar" in t) {
                  if (propio) t.bar = barraIzq
                  else {
                    if (!api) api = lateral.apiPara(modelData)
                    t.bar = api
                  }
                }
                if ("moduleName" in t) t.moduleName = modelData
                if ("settings" in t) t.settings = ({})
                lateral.bar.marcarLateral(t, true)
              }
              Component.onDestruction: if (carga.item) lateral.bar.marcarLateral(carga.item, false)
            }
          }
        }
      }
    }
  }

  // Puente: une la tarjeta abierta (Wi-Fi, volumen...) con esta barra, con
  // curvas cóncavas y el mismo vidrio, para que parezca salir de la barra.
  readonly property var tarjeta: bar.puenteLateral && bar.activePopout
    && bar.puenteLateral.owner === bar.activePopout ? bar.puenteLateral : null

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: vPuente
      required property var modelData
      screen: modelData
      readonly property bool activa: !!lateral.tarjeta && lateral.tarjeta.screen === modelData.name
      visible: activa || dib.s > 0.001
      anchors { top: true; bottom: true; left: true }
      implicitWidth: Math.max(lateral.grosor + lateral.radio + 2, dib.tx + 2)
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "kaycabel-puente"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      Item {
        id: dib
        anchors.fill: parent
        property real tx: 0
        property real ty: 0
        property real th: 0
        readonly property var t: vPuente.activa ? lateral.tarjeta : null
        onTChanged: if (t) { tx = t.x; ty = t.y; th = t.height }
        Behavior on ty { enabled: dib.s > 0.5; NumberAnimation { duration: K.Estilo.dur(K.Estilo.suave); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
        Behavior on th { enabled: dib.s > 0.5; NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

        property real s: vPuente.activa ? 1 : 0
        Behavior on s {
          NumberAnimation {
            duration: Style.duration(dib.s < (vPuente.activa ? 1 : 0) ? 200 : 130)
            easing.type: Easing.Bezier
            easing.bezierCurve: Style.easeOut
          }
        }

        readonly property real xb: lateral.grosor
        readonly property real r: 20 * s   // curva de la unión, igual que Extension.qml
        // Crece desde la barra hasta la tarjeta (+1 para tapar la unión)
        readonly property real xf: xb + s * Math.max(0, tx + 1 - xb)

        Shape {
          anchors.fill: parent
          opacity: Math.min(1, dib.s * 1.6)
          preferredRendererType: Shape.CurveRenderer
          ShapePath {
            fillColor: lateral.colorVidrio
            strokeColor: "transparent"
            strokeWidth: 0
            startX: dib.xb
            startY: dib.ty - dib.r
            PathArc {
              x: dib.xb + dib.r; y: dib.ty
              radiusX: Math.max(0.01, dib.r); radiusY: Math.max(0.01, dib.r)
              direction: PathArc.Counterclockwise
            }
            PathLine { x: Math.max(dib.xf, dib.xb + dib.r); y: dib.ty }
            PathLine { x: Math.max(dib.xf, dib.xb + dib.r); y: dib.ty + dib.th }
            PathLine { x: dib.xb + dib.r; y: dib.ty + dib.th }
            PathArc {
              x: dib.xb; y: dib.ty + dib.th + dib.r
              radiusX: Math.max(0.01, dib.r); radiusY: Math.max(0.01, dib.r)
              direction: PathArc.Counterclockwise
            }
            PathLine { x: dib.xb; y: dib.ty - dib.r }
          }
        }
      }
    }
  }
}
