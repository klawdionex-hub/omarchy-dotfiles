# Estilo Kay

Las reglas visuales de este escritorio. Todo lo nuevo (hecho desde cero o
adaptado de un repositorio) se arma con estas piezas para que encaje solo,
sin tener que pedir cambios de color o de estilo.

Muestrario con todas las piezas: `omarchy-shell -q kaycabel.widgets muestrario`

## Cómo usarlo en un plugin

```qml
import "../kaycabel.estilo" as K

K.Vidrio {                 // tarjeta de vidrio
  width: 300; height: 120
  K.Texto { text: "Hola"; font.pixelSize: K.Estilo.letra.grande }
}
```

Siempre con `as K` (así no choca con piezas propias del plugin que se llamen igual).

## Reglas

**Colores**
- Fondo de todo panel: `K.Estilo.vidrio` (fondo del tema al 48 %, difuminado por Hyprland).
- Nada de rojo ni acentos de color en la interfaz. Lo activo es gris claro
  (`Estilo.activo`) con texto oscuro (`Estilo.sobreActivo`).
- Rellenos solo blancos suaves: `rellenoSuave` (reposo), `rellenoHover`
  (mouse encima), `rellenoFuerte` (presionado).
- Texto: `texto`, `textoTenue` (secundario), `textoApagado` (pie, ayuda).
- Los colores siguen el tema (Bosque Gris); no escribir colores a mano.

**Forma**
- Sin bordes ni contornos (excepto la guía punteada de zonas para soltar).
- Sin bordes negros alrededor de la pantalla: el fondo se ve completo.
- Esquinas: `radio.chico` 10 (filas), `radio.medio` 14 (botones, miniaturas),
  `radio.grande` 20 (tarjetas), `radio.panel` 22 (paneles grandes);
  pastillas = altura / 2.
- Paneles unidos a la barra o la orilla llevan curvas cóncavas (ver Puente.qml).
- Separaciones: `espacio.xs/sm/md/lg/xl` = 4/8/12/16/20.

**Letra e íconos**
- Fuente del tema (`Estilo.fuente`). Tamaños: nota 10, chica 11, normal 12,
  media 13, grande 14, título 15.
- Íconos: Material Design de la fuente Nerd (`K.Icono { glifo: "\u{F0349}" }`),
  catálogo en https://pictogrammers.com/library/mdi/ . Grises, nunca a color.
- Íconos de apps: los del tema, en gris como en el dock.

**Movimiento**
- Duraciones con `K.Estilo.dur(...)`: `rapida` 120 (colores), `normal` 160
  (aparecer), `suave` 220 (paneles). Curva `Estilo.curva` (OutCubic).
- Las animaciones se apagan solas con el modo juego / animaciones apagadas.

**Comportamiento (minimalista)**
- Lo escondido queda invisible hasta pasar el mouse justo encima.
- Orillas: abrir tras `esperaOrilla` (300 ms) quieto; cerrar `esperaCierre` (400 ms) después de salir.
- Detalles al dejar el mouse sobre algo: `esperaTarjeta` (1.2 s).
- Nada aparece solo en pantalla ni hace ruido.

**Fluidez y transiciones**
- Todo lo que aparece con fundido también se va con fundido: nunca
  `visible: abierto`; usar `opacity: abierto ? 1 : 0` y `visible: opacity > 0.01`.
- Paneles dentro de Loader: mantener el Loader activo `Estilo.suave` ms tras
  cerrar (Timer) para que se desvanezca; mientras se va, sin foco de teclado ni clics.
- Entradas: fundido + escala 0.96 → 1 (OutCubic). Salidas: un poco más cortas.
- GIF (AnimatedImage): `playing` solo mientras se ve (`property bool debe`);
  un GIF oculto que sigue animándose gasta procesador todo el tiempo.
- Animaciones infinitas solo con `running:` ligado a que se vea.
- Meta: shell en reposo ≈ 0 % de CPU (medir con /proc/<pid>/stat, 10-15 s,
  en un escritorio vacío; la terminal animada infla la cifra de Hyprland).

**Teclado**
- Toda lista o cuadrícula con foco de teclado se recorre con flechas
  (Re Pág/Av Pág para saltar), Enter elige y Esc cierra; la elegida se resalta
  igual que con el mouse (escala 1.05 + relleno más claro).
- Desde una caja de búsqueda, flecha abajo (o Tab) pasa a los resultados y
  flecha arriba en la primera fila regresa.
- Si la lista carga más al final, conservar selección y desplazamiento al sumar.

**Batería y rendimiento**
- Todo panel dentro de un `Loader`: cerrado no existe y no gasta.
- Temporizadores solo mientras algo se ve (`running: visible && ...`).
- Internet solo cuando el usuario abre algo; con caché y límites.
- Nada corriendo en segundo plano salvo que escuche eventos (sin sondeo).
- Capas con vidrio: añadir su namespace a la regla de blur de
  `~/.config/hypr/looknfeel.lua`.
- No duplicar lo que ya existe (revisar barra, lateral, tablero, widgets, indicadores).

## Piezas

| Pieza | Para qué |
|---|---|
| `Vidrio` | tarjeta o panel de vidrio (aparece con fundido) |
| `Texto` | texto (`tono: "tenue"` / `"apagado"`) |
| `Icono` | ícono Nerd (`glifo`) |
| `Boton` | botón redondo de ícono (`lleno: true` = acción principal) |
| `Chip` | pastilla de filtro/opción (`activo`) |
| `Interruptor` | fila con interruptor |
| `Opcion` | fila de menú (`flecha`, `detalle`, `marcada`) |
| `Campo` | caja de texto tipo pastilla (`aceptado`, `cancelado`) |
| `ImagenRedonda` | imagen o GIF con esquinas redondas |
| `Separador` | línea fina |

## Adaptar un repositorio ajeno (Caelestia, end-4, etc.)

1. Leer qué hace y qué servicios propios usa (Appearance, Config, Colors...):
   se reescribe adaptado, no se copia tal cual.
2. Cambiar sus colores (Material You, acentos, rojos) por los del Estilo.
3. Quitar bordes, contornos y sombras duras; fondo = `Estilo.vidrio`.
4. Igualar esquinas, tamaños de letra y duraciones a las de esta guía.
5. Cambiar sus íconos por los equivalentes Material de la fuente Nerd.
6. Ponerlo dentro de un Loader y pausar lo que no se ve.
7. Revisar que no duplique algo del escritorio.
8. Dar crédito y respetar la licencia en el README de omarchy-dotfiles.
9. Probar con captura (escritorio vacío), `omarchy restart shell`, respaldo y
   `respaldo-omarchy`.
