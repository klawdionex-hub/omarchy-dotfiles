pragma Singleton
import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// Estilo Kay: las reglas visuales de todo el escritorio en un solo lugar.
// Úsalo desde cualquier plugin con:   import "../kaycabel.estilo"
// y escribe Estilo.vidrio, Estilo.radio.medio, Estilo.dur(Estilo.normal)...
// Guía completa: ~/.config/omarchy/plugins/kaycabel.estilo/GUIA.md
Singleton {
  id: e

  // ---------- Colores ----------
  // Vidrio: el fondo del tema con transparencia; Hyprland lo difumina si el
  // namespace de la capa está en la regla de blur de looknfeel.lua.
  readonly property color fondoTema: Commons.Color.popups.background
  readonly property real tonoVidrio: 0.48          // tarjetas, paneles, menús
  readonly property real tonoBarra: 0.65           // barra con el mouse encima
  readonly property color vidrio: Qt.rgba(fondoTema.r, fondoTema.g, fondoTema.b, tonoVidrio)
  readonly property color vidrioBarra: Qt.rgba(fondoTema.r, fondoTema.g, fondoTema.b, tonoBarra)

  // Texto
  readonly property color texto: Commons.Color.foreground
  readonly property color textoTenue: Qt.rgba(texto.r, texto.g, texto.b, 0.6)
  readonly property color textoApagado: Qt.rgba(texto.r, texto.g, texto.b, 0.45)

  // Rellenos blancos suaves (nunca colores): reposo, mouse encima, presionado
  readonly property color rellenoSuave: Qt.rgba(1, 1, 1, 0.06)
  readonly property color rellenoHover: Qt.rgba(1, 1, 1, 0.10)
  readonly property color rellenoFuerte: Qt.rgba(1, 1, 1, 0.14)
  readonly property color lineaSutil: Qt.rgba(1, 1, 1, 0.10)   // separadores
  readonly property color bordeGuia: Qt.rgba(1, 1, 1, 0.14)    // zonas para soltar
  readonly property color bordeGuiaActivo: Qt.rgba(1, 1, 1, 0.55)

  // Lo activo/seleccionado: gris claro con texto oscuro (en lugar de un acento de color)
  readonly property color activo: Qt.rgba(0.88, 0.88, 0.88, 1)
  readonly property color sobreActivo: "#1a1a1a"
  readonly property color barraLlena: Qt.rgba(1, 1, 1, 0.35)   // volumen, progreso
  readonly property color barraPista: Qt.rgba(1, 1, 1, 0.10)

  // Velo oscuro sobre imágenes (para texto encima de una foto)
  readonly property color velo: Qt.rgba(0, 0, 0, 0.55)

  // ---------- Formas ----------
  readonly property QtObject radio: QtObject {
    readonly property int chico: 10     // filas de lista, celdas
    readonly property int medio: 14     // botones, miniaturas, tarjetas chicas
    readonly property int grande: 20    // paneles, tarjetas, menús
    readonly property int panel: 22     // paneles grandes (menú, buscador)
  }
  readonly property QtObject espacio: QtObject {
    readonly property int xs: 4
    readonly property int sm: 8
    readonly property int md: 12
    readonly property int lg: 16
    readonly property int xl: 20
  }

  // ---------- Letra e iconos ----------
  readonly property string fuente: Style.font.family
  readonly property QtObject letra: QtObject {
    readonly property int nota: 10      // pie de foto, ayuda
    readonly property int chica: 11
    readonly property int normal: 12
    readonly property int media: 13
    readonly property int grande: 14    // títulos de fila
    readonly property int titulo: 15
  }
  readonly property QtObject icono: QtObject {
    readonly property int chico: 14
    readonly property int normal: 16
    readonly property int grande: 18
    readonly property int enorme: 28
  }

  // ---------- Movimiento ----------
  // Usa siempre Estilo.dur(...): respeta "animaciones apagadas" de Omarchy y el modo juego.
  readonly property int rapida: 120     // colores, hover
  readonly property int normal: 160     // aparecer/desaparecer
  readonly property int suave: 220      // paneles que se abren
  readonly property int curva: Easing.OutCubic
  function dur(ms) { return Style.duration(ms) }

  // ---------- Comportamiento ----------
  readonly property int esperaOrilla: 300    // ms quieto en una orilla antes de abrir
  readonly property int esperaCierre: 400    // ms tras salir antes de cerrar
  readonly property int esperaTarjeta: 1200  // ms quieto sobre algo para mostrar detalles

  // ---------- GIFs: reanimar tras prender o suspender ----------
  // Sube en uno cuando el equipo vuelve de suspensión (salto de reloj) y
  // poco después de arrancar; cada Reanimador escucha y prende su GIF.
  property int reanimar: 0
  property double ultimoTic: Date.now()
  property Timer vigiaSueno: Timer {
    interval: 3000; repeat: true; running: true
    onTriggered: {
      var ahora = Date.now()
      if (ahora - e.ultimoTic > 12000) e.reanimar++
      e.ultimoTic = ahora
    }
  }
  property Timer alArrancar: Timer {
    property int veces: 0
    interval: 6000; repeat: true; running: veces < 3
    onTriggered: { e.reanimar++; veces++ }
  }
}
